package terratest

import (
	"context"
	"io"
	"net/http"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/gruntwork-io/terratest/modules/terraform/v2"
)

func TestDeployedAppRevealsBudgetFromKeyVault(t *testing.T) {
	if os.Getenv("RUN_TERRATEST") != "true" {
		t.Skip("set RUN_TERRATEST=true to test the already-deployed App Service")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	terraformOptions := &terraform.Options{
		TerraformDir: "../terraform",
		NoColor:      true,
	}

	terraform.InitContext(t, ctx, terraformOptions)
	hostname := terraform.OutputRequiredContext(t, ctx, terraformOptions, "app_service_url")

	client := &http.Client{Timeout: 15 * time.Second}
	baseURL := "https://" + hostname
	page, err := client.Get(baseURL)
	if err != nil {
		t.Fatalf("GET %s failed: %v", baseURL, err)
	}
	defer page.Body.Close()

	if page.StatusCode != http.StatusOK {
		t.Fatalf("GET %s: expected HTTP %d, got %d", baseURL, http.StatusOK, page.StatusCode)
	}

	revealRequest, err := http.NewRequestWithContext(ctx, http.MethodPost, baseURL+"/reveal-budget", nil)
	if err != nil {
		t.Fatalf("create reveal request: %v", err)
	}

	revealResponse, err := client.Do(revealRequest)
	if err != nil {
		t.Fatalf("POST %s/reveal-budget failed: %v", baseURL, err)
	}
	defer revealResponse.Body.Close()

	if revealResponse.StatusCode != http.StatusOK {
		t.Fatalf("POST %s/reveal-budget: expected HTTP %d, got %d", baseURL, http.StatusOK, revealResponse.StatusCode)
	}

	body, err := io.ReadAll(revealResponse.Body)
	if err != nil {
		t.Fatalf("read reveal response: %v", err)
	}
	if !strings.Contains(string(body), `id="budget"`) {
		t.Fatal("reveal response did not contain the budget element")
	}
}