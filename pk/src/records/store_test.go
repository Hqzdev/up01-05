package records

import (
	"testing"

	"prolet/src/order"
)

func TestRejectedOrderLeavesHistoryEmpty(t *testing.T) {
	store, err := Open(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	defer store.Close()
	r := order.New("С245", "2", "может")
	if err := store.Save("Сотрудник", r, r.Calculate()); err != nil {
		t.Fatal(err)
	}
	rows, err := store.History()
	if err != nil {
		t.Fatal(err)
	}
	if len(rows) != 0 {
		t.Fatalf("Отказ попал в историю: %v", rows)
	}
}
