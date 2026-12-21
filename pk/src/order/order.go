package order

import (
	"math/big"
	"regexp"
	"strings"
)

const (
	Company    = "Завод металлоконструкций «Пролёт»"
	Rejected   = "Ввод не принят"
	cuttingFee = 6000
)

var prices = map[string]int64{
	"С245":        74000,
	"С345":        81000,
	"Нержавеющая": 190000,
}
var decimal = regexp.MustCompile(`^[0-9]+([.,][0-9]+)?$`)

type Request struct {
	Grade, Tons, Cutting string
}

func New(grade, tons, cutting string) Request {
	return Request{
		Grade:   strings.TrimSpace(grade),
		Tons:    strings.TrimSpace(tons),
		Cutting: strings.TrimSpace(cutting),
	}
}

type Quote struct {
	Text     string
	Accepted bool
}

func (r Request) Calculate() Quote {
	rate, ok := prices[r.Grade]
	if !ok || (r.Cutting != "да" && r.Cutting != "нет") || !decimal.MatchString(r.Tons) {
		return Quote{Text: Rejected}
	}
	// Десятичную массу храним как точную дробь, чтобы не округлять стоимость.
	mass, ok := new(big.Rat).SetString(strings.ReplaceAll(r.Tons, ",", "."))
	if !ok || mass.Sign() <= 0 {
		return Quote{Text: Rejected}
	}
	total := new(big.Rat).Mul(mass, big.NewRat(rate, 1))
	if r.Cutting == "да" {
		total.Add(total, big.NewRat(cuttingFee, 1))
	}
	digits, _ := total.FloatPrec()
	return Quote{Text: "Заказ в производство: " + total.FloatString(digits), Accepted: true}
}
