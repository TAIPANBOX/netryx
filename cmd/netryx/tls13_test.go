package main

import (
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/tls"
	"crypto/x509"
	"net"
	"path/filepath"
	"testing"
	"time"
)

// The console is an endpoint whose both ends we control (a browser and the
// router), so nothing may talk it down to TLS 1.2, where an active attacker
// could pick a classical key exchange. A 1.3 client gets the hybrid
// X25519MLKEM768 that Go negotiates by default.
func ownTLSListener(t *testing.T) net.Listener {
	t.Helper()
	dir := t.TempDir()
	key, _ := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	der := selfSigned(t, key, &key.PublicKey)
	kb, _ := x509.MarshalECPrivateKey(key)
	crt, k := filepath.Join(dir, "c.pem"), filepath.Join(dir, "k.pem")
	writePEM(t, crt, "CERTIFICATE", der)
	writePEM(t, k, "EC PRIVATE KEY", kb)
	conf := tlsFor("192.168.1.1:8788", crt, k, "")
	if conf == nil {
		t.Fatal("no TLS config for a house address with a good pair")
	}
	ln, err := tls.Listen("tcp", "127.0.0.1:0", conf)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { ln.Close() })
	go func() {
		for {
			c, err := ln.Accept()
			if err != nil {
				return
			}
			go func() {
				defer c.Close()
				c.SetDeadline(time.Now().Add(5 * time.Second))
				_ = c.(*tls.Conn).Handshake()
			}()
		}
	}()
	return ln
}

func TestTheConsoleRefusesATLS12Client(t *testing.T) {
	ln := ownTLSListener(t)
	d := &tls.Dialer{Config: &tls.Config{InsecureSkipVerify: true, MaxVersion: tls.VersionTLS12}, NetDialer: &net.Dialer{Timeout: 5 * time.Second}}
	c, err := d.Dial("tcp", ln.Addr().String())
	if err == nil {
		c.Close()
		t.Fatal("a TLS 1.2-only client was let in: an active attacker could pick a classical key exchange")
	}
}

func TestTheConsoleNegotiatesTLS13WithTheHybridKeyExchange(t *testing.T) {
	ln := ownTLSListener(t)
	d := &tls.Dialer{Config: &tls.Config{InsecureSkipVerify: true}, NetDialer: &net.Dialer{Timeout: 5 * time.Second}}
	c, err := d.Dial("tcp", ln.Addr().String())
	if err != nil {
		t.Fatalf("a TLS 1.3 client is refused: %v", err)
	}
	defer c.Close()
	st := c.(*tls.Conn).ConnectionState()
	if st.Version != tls.VersionTLS13 {
		t.Errorf("version %#x, want TLS 1.3", st.Version)
	}
	if st.CurveID != tls.X25519MLKEM768 {
		t.Errorf("key exchange %v, want X25519MLKEM768", st.CurveID)
	}
}
