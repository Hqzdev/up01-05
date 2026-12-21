package console

import (
	"bufio"
	"io"
	"strings"

	"prolet/src/order"
)

func Run(input io.Reader) string {
	scanner := bufio.NewScanner(input)
	if !scanner.Scan() {
		return order.Rejected
	}
	fields := strings.Split(scanner.Text(), ";")
	if len(fields) != 3 {
		return order.Rejected
	}
	return order.New(fields[0], fields[1], fields[2]).Calculate().Text
}
