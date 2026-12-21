package main

import (
	"flag"
	"fmt"
	"log"
	"net/http"
	"os"
	"runtime"
	"strings"
	"time"
	_ "time/tzdata"

	"prolet/src/console"
	"prolet/src/order"
	"prolet/src/records"
	"prolet/src/web"
)

func employeeName() string {
	if runtime.GOOS == "windows" {
		return strings.TrimSpace(os.Getenv("USERNAME"))
	}
	return strings.TrimSpace(os.Getenv("PROLET_EMPLOYEE"))
}

func serve() error {
	store, err := records.Open(".")
	if err != nil {
		return err
	}
	defer store.Close()
	addr := "127.0.0.1:8505"
	public := "http://127.0.0.1:8505/"
	if os.Getenv("PROLET_CONTAINER") == "1" {
		addr = ":8505"
		public = "http://localhost:8080/"
	}
	server := &http.Server{
		Addr:              addr,
		Handler:           web.New(store, employeeName()),
		ReadHeaderTimeout: 5 * time.Second,
	}
	fmt.Println("Откройте " + public + " в браузере. Для остановки нажмите Ctrl+C.")
	return server.ListenAndServe()
}

func main() {
	mode := flag.String("mode", "web", "Режим запуска (web, console, about)")
	flag.Parse()
	switch *mode {
	case "about":
		fmt.Println(order.Company)
	case "console":
		fmt.Println(console.Run(os.Stdin))
	case "web":
		if err := serve(); err != nil {
			log.Fatal(err)
		}
	default:
		log.Fatal("Используйте -mode web, -mode console или -mode about")
	}
}
