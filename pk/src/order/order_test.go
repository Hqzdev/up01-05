package order

import "testing"

func TestCalculate(t *testing.T) {
	for _, tc := range []struct{ grade, tons, cutting, want string }{
		{"С245", "2", "нет", "148000"},
		{"С245", "2", "да", "154000"},
		{"С345", "1,5", "да", "127500"},
		{"Нержавеющая", "0.5", "нет", "95000"},
		{"С245", "0,00001", "нет", "0.74"},
	} {
		q := New(tc.grade, tc.tons, tc.cutting).Calculate()
		if !q.Accepted || q.Text != "Заказ в производство: "+tc.want {
			t.Errorf("%+v: %v", tc, q)
		}
	}
}
