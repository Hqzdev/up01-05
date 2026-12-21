package web

import (
	"embed"
	"html/template"
	"log"
	"net/http"
	"strings"
	"sync"

	"prolet/src/order"
	"prolet/src/records"
)

//go:embed templates/index.html static/style.css
var assets embed.FS

type page struct {
	Company, Employee string
	Order             order.Request
	Result            string
	Rejected          bool
	History           []string
	LastLine          string
}

type form struct {
	mu       sync.Mutex
	view     *template.Template
	store    *records.Store
	employee string
}

func New(store *records.Store, employee string) http.Handler {
	mux := http.NewServeMux()
	mux.Handle("GET /static/style.css", http.FileServer(http.FS(assets)))
	mux.Handle("/{$}", &form{
		view:  template.Must(template.ParseFS(assets, "templates/index.html")),
		store: store, employee: employee,
	})
	return mux
}

func (f *form) process(r *http.Request) (page, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	data := page{Company: order.Company, Employee: f.employee}
	if r.Method == http.MethodPost {
		values := r.PostForm
		data.Employee = strings.Join(strings.Fields(values.Get("employee")), " ")
		if values.Get("action") == "clear" {
			if err := f.store.Clear(); err != nil {
				return data, err
			}
		} else {
			data.Order = order.New(values.Get("grade"), values.Get("tons"), values.Get("cutting"))
			quote := data.Order.Calculate()
			data.Result = quote.Text
			data.Rejected = !quote.Accepted
			if err := f.store.Save(data.Employee, data.Order, quote); err != nil {
				return data, err
			}
		}
	}
	history, err := f.store.History()
	data.History = history
	if len(history) > 0 {
		data.LastLine = history[len(history)-1]
	}
	return data, err
}

func (app *form) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	if r.Method == http.MethodPost {
		r.Body = http.MaxBytesReader(w, r.Body, 4096)
		if err := r.ParseForm(); err != nil {
			http.Error(w, order.Rejected, http.StatusBadRequest)
			return
		}
	} else if r.Method != http.MethodGet {
		w.Header().Set("Allow", "GET, POST")
		http.Error(w, "Метод не поддерживается", http.StatusMethodNotAllowed)
		return
	}
	data, err := app.process(r)
	if err != nil {
		log.Print(err)
		http.Error(w, "Проверьте доступ к файлам истории и журнала", 500)
		return
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	if err := app.view.Execute(w, data); err != nil {
		log.Print(err)
	}
}
