// fetchmodel is the downloader behind lib.fetchmodel. It is not a CLI: the
// only caller is the fixed-output derivation, which passes the repository,
// the pinned revision and the include globs, and verifies the resulting tree.
package main

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path"
	"path/filepath"
	"strings"
	"sync"
	"time"
)

const (
	hfEndpoint = "https://huggingface.co"
	attempts   = 5
)

type fileSpec struct {
	Path   string
	Size   int64
	SHA256 string
}

type apiFile struct {
	RFilename string `json:"rfilename"`
	Size      int64  `json:"size"`
	LFS       *struct {
		SHA256 string `json:"sha256"`
		Size   int64  `json:"size"`
	} `json:"lfs"`
}

type apiInfo struct {
	SHA      string    `json:"sha"`
	Siblings []apiFile `json:"siblings"`
}

func main() {
	if len(os.Args) < 4 {
		fmt.Fprintln(os.Stderr, "usage: fetchmodel <repo> <rev> <include-json> [out]")
		os.Exit(2)
	}
	repo, rev, includesJSON := os.Args[1], os.Args[2], os.Args[3]

	out := os.Getenv("out")
	if len(os.Args) >= 5 {
		out = os.Args[4]
	}
	if out == "" {
		fatal(errors.New("output directory is unset (no $out)"))
	}

	var includes []string
	if err := json.Unmarshal([]byte(includesJSON), &includes); err != nil {
		fatal(fmt.Errorf("parsing include globs: %w", err))
	}
	if len(includes) == 0 {
		includes = []string{"*.gguf"}
	}

	ctx := context.Background()
	client := newClient(envInt("FETCHMODEL_JOBS", 8))

	info, err := fetchInfo(ctx, client, repo, rev)
	if err != nil {
		fatal(err)
	}

	var files []fileSpec
	for _, f := range info.Siblings {
		if !matches(f.RFilename, includes) {
			continue
		}
		spec := fileSpec{Path: f.RFilename, Size: f.Size}
		if f.LFS != nil {
			spec.SHA256 = f.LFS.SHA256
			if f.LFS.Size > 0 {
				spec.Size = f.LFS.Size
			}
		}
		files = append(files, spec)
	}
	if len(files) == 0 {
		fatal(fmt.Errorf("no files match %v in %s@%s", includes, repo, info.SHA))
	}

	if err := downloadAll(ctx, client, repo, info.SHA, files, out); err != nil {
		fatal(err)
	}
}

func fatal(err error) {
	fmt.Fprintf(os.Stderr, "fetchmodel: %v\n", err)
	os.Exit(1)
}

func newClient(jobs int) *http.Client {
	transport := http.DefaultTransport.(*http.Transport).Clone()
	transport.MaxIdleConnsPerHost = jobs
	transport.MaxConnsPerHost = jobs
	return &http.Client{Transport: transport}
}

func downloadAll(ctx context.Context, client *http.Client, repo, rev string, files []fileSpec, out string) error {
	if err := os.MkdirAll(out, 0755); err != nil {
		return err
	}

	jobs := envInt("FETCHMODEL_JOBS", 8)
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()

	var (
		wg       sync.WaitGroup
		mu       sync.Mutex
		firstErr error
	)
	queue := make(chan fileSpec)
	worker := func() {
		defer wg.Done()
		for f := range queue {
			if ctx.Err() != nil {
				return
			}
			if err := fetchOne(ctx, client, repo, rev, f, out); err != nil {
				mu.Lock()
				if firstErr == nil {
					firstErr = err
				}
				mu.Unlock()
				cancel()
				return
			}
		}
	}
	wg.Add(jobs)
	for i := 0; i < jobs; i++ {
		go worker()
	}
feed:
	for _, f := range files {
		select {
		case queue <- f:
		case <-ctx.Done():
			break feed
		}
	}
	close(queue)
	wg.Wait()
	return firstErr
}

func fetchOne(ctx context.Context, client *http.Client, repo, rev string, f fileSpec, out string) error {
	if err := safePath(f.Path); err != nil {
		return err
	}
	dest := filepath.Join(out, filepath.FromSlash(f.Path))
	if err := os.MkdirAll(filepath.Dir(dest), 0755); err != nil {
		return err
	}
	part := dest + ".part"
	src := fmt.Sprintf("%s/%s/resolve/%s/%s", hfEndpoint, repo, url.PathEscape(rev), escapePath(f.Path))

	var lastErr error
	for attempt := 1; attempt <= attempts; attempt++ {
		n, err := transfer(ctx, client, src, part)
		if err == nil && f.Size > 0 && n != f.Size {
			err = fmt.Errorf("size mismatch: got %d, want %d", n, f.Size)
			_ = os.Remove(part)
		}
		if err == nil && f.SHA256 != "" {
			got, hashErr := sha256File(part)
			if hashErr != nil {
				err = hashErr
			} else if got != f.SHA256 {
				err = fmt.Errorf("sha256 mismatch: got %s, want %s", got, f.SHA256)
				_ = os.Remove(part)
			}
		}
		if err == nil {
			if err := os.Rename(part, dest); err != nil {
				return err
			}
			if err := os.Chmod(dest, 0644); err != nil {
				return err
			}
			fmt.Fprintf(os.Stderr, "ok: %s (%d bytes)\n", f.Path, n)
			return nil
		}
		lastErr = err
		if ctx.Err() != nil {
			break
		}
		fmt.Fprintf(os.Stderr, "retry %d/%d %s: %v\n", attempt, attempts, f.Path, err)
		select {
		case <-time.After(time.Duration(1<<uint(attempt-1)) * time.Second):
		case <-ctx.Done():
		}
	}
	return fmt.Errorf("%s: %w", f.Path, lastErr)
}

func transfer(ctx context.Context, client *http.Client, src, part string) (int64, error) {
	f, err := os.OpenFile(part, os.O_CREATE|os.O_RDWR, 0644)
	if err != nil {
		return 0, err
	}
	defer f.Close()

	st, err := f.Stat()
	if err != nil {
		return 0, err
	}
	offset := st.Size()

	req, err := http.NewRequestWithContext(ctx, http.MethodGet, src, nil)
	if err != nil {
		return offset, err
	}
	req.Header.Set("User-Agent", "fetchmodel/0.2")
	if tok := os.Getenv("HF_TOKEN"); tok != "" {
		req.Header.Set("Authorization", "Bearer "+tok)
	}
	if offset > 0 {
		req.Header.Set("Range", fmt.Sprintf("bytes=%d-", offset))
	}

	resp, err := client.Do(req)
	if err != nil {
		return offset, err
	}
	defer resp.Body.Close()

	switch resp.StatusCode {
	case http.StatusOK:
		if offset > 0 {
			// The server ignored the range; start over.
			if err := f.Truncate(0); err != nil {
				return offset, err
			}
			offset = 0
		}
	case http.StatusPartialContent:
		if offset == 0 {
			return 0, errors.New("unexpected 206 without a Range request")
		}
	case http.StatusRequestedRangeNotSatisfiable:
		return offset, nil
	case http.StatusUnauthorized, http.StatusForbidden:
		return offset, fmt.Errorf("HTTP %d: set HF_TOKEN for gated repositories", resp.StatusCode)
	default:
		return offset, fmt.Errorf("HTTP %s", resp.Status)
	}

	if _, err := f.Seek(offset, io.SeekStart); err != nil {
		return offset, err
	}
	n, err := io.Copy(f, resp.Body)
	if err != nil {
		return offset + n, err
	}
	if err := f.Sync(); err != nil {
		return offset + n, err
	}
	return offset + n, nil
}

func fetchInfo(ctx context.Context, client *http.Client, repo, rev string) (*apiInfo, error) {
	src := fmt.Sprintf("%s/api/models/%s/revision/%s?blobs=true", hfEndpoint, escapePath(repo), url.PathEscape(rev))
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, src, nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("User-Agent", "fetchmodel/0.2")
	if tok := os.Getenv("HF_TOKEN"); tok != "" {
		req.Header.Set("Authorization", "Bearer "+tok)
	}
	resp, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode == http.StatusUnauthorized || resp.StatusCode == http.StatusForbidden {
		return nil, fmt.Errorf("HTTP %d for %s: set HF_TOKEN for gated repositories", resp.StatusCode, repo)
	}
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("HTTP %s for %s", resp.Status, repo)
	}
	var info apiInfo
	if err := json.NewDecoder(resp.Body).Decode(&info); err != nil {
		return nil, fmt.Errorf("decoding repository info: %w", err)
	}
	if info.SHA == "" {
		return nil, errors.New("repository info has no commit sha")
	}
	return &info, nil
}

func sha256File(p string) (string, error) {
	f, err := os.Open(p)
	if err != nil {
		return "", err
	}
	defer f.Close()
	h := sha256.New()
	if _, err := io.Copy(h, f); err != nil {
		return "", err
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

func safePath(p string) error {
	if p == "" || strings.HasPrefix(p, "/") {
		return fmt.Errorf("unsafe path %q", p)
	}
	for _, seg := range strings.Split(p, "/") {
		if seg == "" || seg == "." || seg == ".." {
			return fmt.Errorf("unsafe path %q", p)
		}
	}
	return nil
}

func escapePath(p string) string {
	segments := strings.Split(p, "/")
	for i, s := range segments {
		segments[i] = url.PathEscape(s)
	}
	return strings.Join(segments, "/")
}

// matches applies a glob to a repository path. A pattern without a slash only
// matches top-level files, so "*.gguf" does not pull in MTP/ subdirectories.
func matches(p string, patterns []string) bool {
	for _, pattern := range patterns {
		target := p
		if !strings.Contains(pattern, "/") {
			if strings.Contains(p, "/") {
				continue
			}
			target = path.Base(p)
		}
		if ok, err := path.Match(pattern, target); err == nil && ok {
			return true
		}
	}
	return false
}

func envInt(name string, def int) int {
	v := os.Getenv(name)
	if v == "" {
		return def
	}
	n := 0
	for _, r := range v {
		if r < '0' || r > '9' {
			return def
		}
		n = n*10 + int(r-'0')
	}
	if n <= 0 {
		return def
	}
	return n
}
