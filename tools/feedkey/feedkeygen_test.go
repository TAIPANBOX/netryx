package feedkey

import (
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

// TestFeedKeyIsReadOnlyWithApproval runs scripts/feed-keygen.sh with a stand-in for `security`, so
// no keychain is touched, and requires the item to be stored with an empty list of trusted
// programs: without it the program that stored the key, /usr/bin/security, reads it back for any
// process of the user in silence. The key itself must never be a program argument.
func TestFeedKeyIsReadOnlyWithApproval(t *testing.T) {
	root, err := filepath.Abs(repoRoot)
	if err != nil {
		t.Fatal(err)
	}
	realBase64, err := exec.LookPath("base64")
	if err != nil {
		t.Fatal(err)
	}
	dir := t.TempDir()
	for name, body := range map[string]string{
		"uname":  "echo Darwin\n",
		"base64": "[ \"${1:-}\" = -D ] && set -- -d\nexec " + realBase64 + " \"$@\"\n",
		"security": `printf '%s\n' "$*" >>"$STORE/args"
case "$1" in
-i) cat >"$STORE/item" ;;
find-generic-password)
	[ -s "$STORE/item" ] || exit 44
	case " $* " in *" -w "*) sed 's/.* -w "\([^"]*\)".*/\1/' "$STORE/item" ;; esac ;;
*) exit 9 ;;
esac
`,
	} {
		if err := os.WriteFile(filepath.Join(dir, name), []byte("#!/bin/sh\n"+body), 0o755); err != nil {
			t.Fatal(err)
		}
	}
	pub := filepath.Join(dir, "netryx.pem")
	cmd := exec.Command("sh", filepath.Join(root, "scripts", "feed-keygen.sh"))
	cmd.Env = append(os.Environ(), "PATH="+dir+":"+os.Getenv("PATH"), "STORE="+dir, "PUB="+pub)
	if out, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("feed-keygen.sh: %v\n%s", err, out)
	}
	item, err := os.ReadFile(filepath.Join(dir, "item"))
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(string(item), "add-generic-password ") {
		t.Fatal("measured nothing: no item was stored")
	}
	if !strings.Contains(string(item), ` -T "" `) {
		t.Error(`the item is stored without -T "": any process of the user could read the key unasked`)
	}
	args, err := os.ReadFile(filepath.Join(dir, "args"))
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(args), "LS0tLS1CRUdJTi") {
		t.Error("the private key was a program argument")
	}
	if _, err := os.Stat(pub); err != nil {
		t.Errorf("the public key was not kept: %v", err)
	}
}
