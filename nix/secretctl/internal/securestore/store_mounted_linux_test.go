//go:build linux

package securestore

import (
	"errors"
	"os"
	"path/filepath"
	"testing"
)

func TestMountedStoreReadsBackendTokenOnly(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "bws"), []byte("token\n"), 0o400); err != nil {
		t.Fatal(err)
	}
	store := mountedStore{directory: dir}

	value, err := store.Get("bws", "")
	if err != nil || string(value) != "token" {
		t.Fatalf("Get(bws) = %q, %v", value, err)
	}
	if ok, err := store.Exists("bws"); !ok || err != nil {
		t.Fatalf("Exists(bws) = %v, %v", ok, err)
	}
	for _, account := range []string{"other", "cache:secret://bws/agents/id", "../bws", ""} {
		if _, err := store.Get(account, ""); !errors.Is(err, ErrNotFound) {
			t.Fatalf("Get(%q) error = %v, want ErrNotFound", account, err)
		}
	}
	if err := store.Set("bws", []byte("x")); !errors.Is(err, ErrReadOnly) {
		t.Fatalf("Set error = %v, want ErrReadOnly", err)
	}
	if err := store.Delete("bws"); !errors.Is(err, ErrReadOnly) {
		t.Fatalf("Delete error = %v, want ErrReadOnly", err)
	}
}
