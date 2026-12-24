package main

import (
	"prolet/src/order"
	"syscall/js"
)

func main() {
	calculate := js.FuncOf(func(_ js.Value, fields []js.Value) any {
		if len(fields) != 3 {
			return order.Rejected
		}
		return order.New(fields[0].String(), fields[1].String(), fields[2].String()).Calculate().Text
	})
	js.Global().Set("calculateOrder", calculate)
	select {}
}
