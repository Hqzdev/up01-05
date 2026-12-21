package records

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"

	"prolet/src/order"
)

type Store struct {
	historyPath string
	journal     *os.File
}

func Open(dir string) (*Store, error) {
	journal, err := os.OpenFile(filepath.Join(dir, "journal.log"), os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0600)
	if err != nil {
		return nil, err
	}
	return &Store{historyPath: filepath.Join(dir, "history.txt"), journal: journal}, nil
}

func (s *Store) Close() error { return s.journal.Close() }

func (s *Store) History() ([]string, error) {
	data, err := os.ReadFile(s.historyPath)
	if os.IsNotExist(err) {
		return nil, nil
	}
	if err != nil || len(data) == 0 {
		return nil, err
	}
	return strings.Split(strings.TrimSuffix(string(data), "\n"), "\n"), nil
}

func (s *Store) Save(employee string, r order.Request, q order.Quote) error {

	at := time.Now().Format("15:04")
	if !q.Accepted {
		_, err := fmt.Fprintf(s.journal, "[ERROR] %s, %s — %s\n", at, employee, q.Text)
		return err
	}

	historyLine := fmt.Sprintf("%s, %s, %s, %s, %s — %s", at, employee, r.Grade, r.Tons, r.Cutting, q.Text)
	file, err := os.OpenFile(s.historyPath, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0600)
	if employee == "" {
		historyLine = fmt.Sprintf("%s, %s, %s, %s — %s", at, r.Grade, r.Tons, r.Cutting, q.Text)
	}

	if err != nil {
		return err
	}
	_, err = fmt.Fprintln(file, historyLine)
	closeErr := file.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	_, err = fmt.Fprintln(s.journal, "[INFO]", historyLine)
	return err
}

func (s *Store) Clear() error {
	if err := os.WriteFile(s.historyPath, nil, 0600); err != nil {
		return err
	}
	_, err := fmt.Fprintf(s.journal, "[INFO] %s — История очищена\n", time.Now().Format("15:04"))
	return err
}
