//go:build linux

package securestore

import (
	"bytes"
	"errors"
	"os"
	"path/filepath"
	"strings"
)

// MountedTokenDir holds backend tokens that a container platform mounts, such
// as a Kubernetes Secret volume. Containers have no systemd-creds, and a fixed
// path beside the root-owned config avoids an environment override.
const MountedTokenDir = "/etc/secretctl/tokens"

// mountedStore reads one file per backend, named after the backend. It cannot
// write, so nothing else, including the reveal cache, is ever stored here.
type mountedStore struct {
	directory string
}

func (s mountedStore) Get(account, _ string) ([]byte, error) {
	if !isBackendName(account) {
		return nil, ErrNotFound
	}
	value, err := os.ReadFile(filepath.Join(s.directory, account))
	if errors.Is(err, os.ErrNotExist) {
		return nil, ErrNotFound
	}
	if err != nil {
		return nil, err
	}
	return bytes.TrimSpace(value), nil
}

func (s mountedStore) Exists(account string) (bool, error) {
	value, err := s.Get(account, "")
	clear(value)
	if errors.Is(err, ErrNotFound) {
		return false, nil
	}
	return err == nil, err
}

func (mountedStore) Set(string, []byte) error { return ErrReadOnly }
func (mountedStore) Delete(string) error      { return ErrReadOnly }

func isBackendName(account string) bool {
	return account != "" && !strings.ContainsAny(account, `/\:.`)
}
