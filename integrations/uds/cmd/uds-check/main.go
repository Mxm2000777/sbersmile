package main

import (
	"context"
	"fmt"
	"log"

	"sbersmile.local/integrations/uds"
)

func main() {
	client, err := uds.FromEnv()
	if err != nil {
		log.Fatal(err)
	}
	if client == nil {
		log.Fatal("Set UDS_COMPANY_ID and UDS_API_KEY on the backend host.")
	}

	settings, err := client.Settings(context.Background())
	if err != nil {
		log.Fatal(err)
	}
	fmt.Printf("UDS connection OK. Company ID: %d. Currency: %s.\n", settings.ID, settings.Currency)
}
