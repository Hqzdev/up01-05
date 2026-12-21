package web

import (
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"prolet/src/records"
)

func TestAssets(t *testing.T) {
	app := New(nil, "")
	rec := httptest.NewRecorder()
	app.ServeHTTP(rec, httptest.NewRequest("GET", "/static/style.css", nil))
	if rec.Code != 200 || !strings.HasPrefix(rec.Header().Get("Content-Type"), "text/css") || !strings.Contains(rec.Body.String(), ".fields") {
		t.Fatal("Стили недоступны")
	}
}

func TestOrderHistory(t *testing.T) {
	dir := t.TempDir()
	open := func() (http.Handler, *records.Store) {
		t.Helper()
		store, err := records.Open(dir)
		if err != nil {
			t.Fatal(err)
		}
		return New(store, "Иван"), store
	}
	app, store := open()
	t.Cleanup(func() { store.Close() })
	submit := func(fields url.Values, count int, expected string) {
		t.Helper()
		req := httptest.NewRequest(http.MethodGet, "/", nil)
		if fields != nil {
			req = httptest.NewRequest(http.MethodPost, "/", strings.NewReader(fields.Encode()))
			req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		}
		rec := httptest.NewRecorder()
		app.ServeHTTP(rec, req)
		body := rec.Body.String()
		if fields == nil && !strings.Contains(body, `name="employee" value="Иван"`) {
			t.Fatal("Не подставлено имя")
		}
		if rec.Code != 200 || strings.Count(body, "<li>") != count || !strings.Contains(body, expected) {
			t.Fatalf("Ожидалось %d записей и %q, ответ %d: %s", count, expected, rec.Code, body)
		}
	}
	journal := func() string {
		t.Helper()
		data, err := os.ReadFile(filepath.Join(dir, "journal.log"))
		if err != nil {
			t.Fatal(err)
		}
		return string(data)
	}
	submit(nil, 0, "История пуста")
	fields := url.Values{"employee": {"Ярослав"}, "grade": {"С245"}, "tons": {"2"}, "cutting": {"нет"}}
	submit(fields, 1, "С245, 2, нет — Заказ в производство: 148000")
	fields.Set("cutting", "может")
	submit(fields, 1, "Ввод не принят")
	fields.Set("cutting", "да")
	fields.Set("employee", "")
	second := "С245, 2, да — Заказ в производство: 154000"
	submit(fields, 2, second)
	store.Close()
	app, store = open()
	submit(nil, 2, second)
	before := journal()
	lines := strings.Split(strings.TrimSpace(before), "\n")
	if len(lines) != 3 || !strings.HasPrefix(lines[0], "[INFO]") || !strings.Contains(lines[0], "148000") ||
		!strings.HasPrefix(lines[1], "[ERROR]") || !strings.Contains(lines[1], "Ввод не принят") ||
		!strings.HasPrefix(lines[2], "[INFO]") || !strings.Contains(lines[2], second) {
		t.Fatal(before)
	}
	submit(url.Values{"action": {"clear"}}, 0, "История пуста")
	store.Close()
	app, store = open()
	submit(nil, 0, "История пуста")
	if after := journal(); !strings.HasPrefix(after, before) || !strings.HasSuffix(after, "История очищена\n") {
		t.Fatal(after)
	}
}
