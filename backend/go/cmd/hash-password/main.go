package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strings"

	"sbersmile/internal/password"
)

func main() {
	scanner := bufio.NewScanner(os.Stdin)
	if !scanner.Scan() {
		log.Fatal("provide the password on standard input")
	}
	hash, err := password.Hash(strings.TrimSuffix(scanner.Text(), "\r"))
	if err != nil {
		log.Fatal(err)
	}
	fmt.Println(hash)
}
