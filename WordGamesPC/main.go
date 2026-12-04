// 단어 게임 (Windows용 실행 파일)
// 더블클릭하면 게임 화면이 창으로 열려요. 같이 뜨는 검은 창을 닫으면 꺼져요.
package main

import (
	_ "embed"
	"errors"
	"fmt"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"time"
)

//go:embed web/index.html
var page []byte

// 주소(포트)가 바뀌면 브라우저에 저장된 최고 기록·단어장이 사라지니 항상 같은 포트를 써요.
const addr = "127.0.0.1:47821"

func main() {
	url := "http://" + addr + "/"
	ln, err := net.Listen("tcp", addr)
	if err != nil {
		// 이미 켜져 있으면 창만 새로 열어요
		openWindow(url)
		return
	}

	mux := http.NewServeMux()
	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/" {
			http.NotFound(w, r)
			return
		}
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		w.Header().Set("Cache-Control", "no-store")
		w.Write(page)
	})
	fmt.Println("단어 게임이 실행 중이에요:", url)
	fmt.Println("게임 창이 안 열리면 위 주소를 브라우저에 붙여 넣으세요.")
	fmt.Println("다 놀았으면 이 검은 창을 닫으면 꺼져요.")
	openWindow(url)
	srv := &http.Server{Handler: mux, ReadHeaderTimeout: 10 * time.Second}
	if err := srv.Serve(ln); err != nil && !errors.Is(err, http.ErrServerClosed) {
		os.Exit(1)
	}
}

// Edge가 있으면 주소창 없는 앱 창으로, 없으면 기본 브라우저로 열어요.
func openWindow(url string) {
	switch runtime.GOOS {
	case "windows":
		for _, dir := range []string{os.Getenv("ProgramFiles(x86)"), os.Getenv("ProgramFiles"), os.Getenv("LocalAppData")} {
			if dir == "" {
				continue
			}
			edge := filepath.Join(dir, "Microsoft", "Edge", "Application", "msedge.exe")
			if _, err := os.Stat(edge); err == nil {
				if exec.Command(edge, "--app="+url, "--window-size=820,920").Start() == nil {
					return
				}
			}
		}
		exec.Command("rundll32", "url.dll,FileProtocolHandler", url).Start()
	case "darwin":
		exec.Command("open", url).Start()
	default:
		exec.Command("xdg-open", url).Start()
	}
}
