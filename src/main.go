// Gateway proxy for qui on FygoOS.
//
// qui only listens on TCP, and the FygoOS gateway needs a Unix socket. This
// proxy listens on the socket and forwards to qui on 127.0.0.1. It also opens
// the external port when the settings file says so, so qui itself never
// listens outside localhost. The settings file is re-read every 5 seconds.
//
// qui runs with baseUrl = prefix. Requests that arrive without the prefix
// (external port, or a gateway that strips it) get it added.
package main

import (
	"context"
	"flag"
	"log"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"os/signal"
	"strconv"
	"strings"
	"syscall"
	"time"
)

var (
	sockPath = flag.String("socket", "app.sock", "Unix socket for the FygoOS gateway")
	prefix   = flag.String("prefix", "/app/qui", "gateway path prefix, also qui's baseUrl")
	target   = flag.String("target", "127.0.0.1:47476", "qui address")
	settings = flag.String("settings", "settings", "settings file (port_access=, port=)")
)

func handler() http.Handler {
	proxy := httputil.NewSingleHostReverseProxy(&url.URL{Scheme: "http", Host: *target})
	proxy.FlushInterval = -1 // stream SSE live updates
	proxy.ErrorHandler = func(w http.ResponseWriter, r *http.Request, err error) {
		http.Error(w, "qui is starting, try again in a few seconds.", http.StatusBadGateway)
	}
	base := strings.TrimSuffix(*prefix, "/")
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != base && !strings.HasPrefix(r.URL.Path, base+"/") {
			r.URL.Path = base + r.URL.Path
			r.URL.RawPath = ""
		}
		proxy.ServeHTTP(w, r)
	})
}

// wantedPort returns the TCP port to open, or 0 when external access is off.
func wantedPort() int {
	b, _ := os.ReadFile(*settings)
	on, port := false, 0
	for _, l := range strings.Split(string(b), "\n") {
		k, v, _ := strings.Cut(strings.TrimSpace(l), "=")
		switch k {
		case "port_access":
			on = v == "true"
		case "port":
			port, _ = strconv.Atoi(v)
		}
	}
	if !on || port < 1024 || port > 65535 {
		return 0
	}
	return port
}

func main() {
	flag.Parse()
	h := handler()

	os.Remove(*sockPath)
	ul, err := net.Listen("unix", *sockPath)
	if err != nil {
		log.Fatal(err)
	}
	os.Chmod(*sockPath, 0666)
	go http.Serve(ul, h)
	log.Printf("listening on %s, forwarding to %s", *sockPath, *target)

	var tcp *http.Server
	current, failed := 0, 0
	sync := func() {
		want := wantedPort()
		if want == current {
			return
		}
		if tcp != nil {
			tcp.Shutdown(context.Background())
			log.Printf("closed port %d", current)
			tcp, current = nil, 0
		}
		if want == 0 {
			return
		}
		ln, err := net.Listen("tcp", ":"+strconv.Itoa(want))
		if err != nil {
			if failed != want {
				log.Printf("cannot open port %d: %v (retrying every 5 s)", want, err)
				failed = want
			}
			return
		}
		failed = 0
		tcp, current = &http.Server{Handler: h}, want
		go tcp.Serve(ln)
		log.Printf("listening on port %d", want)
	}
	sync()

	sig := make(chan os.Signal, 1)
	signal.Notify(sig, syscall.SIGTERM, syscall.SIGINT)
	tick := time.NewTicker(5 * time.Second)
	for {
		select {
		case <-tick.C:
			sync()
		case <-sig:
			ul.Close()
			os.Remove(*sockPath)
			return
		}
	}
}
