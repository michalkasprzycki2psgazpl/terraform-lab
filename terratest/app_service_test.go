package terratest

import (
	"net/http"
	"os"
	"testing"
	"time"

	"github.com/gruntwork-io/terratest/modules/terraform"
)

func TestDeployedAppRespondsOverHTTPS(t *testing.T) {
	if os.Getenv("RUN_TERRATEST") != "true" {
		t.Skip("set RUN_TERRATEST=true to test the already-deployed App Service")
	}

	terraformOptions := &terraform.Options{
		TerraformDir: "../terraform",
		NoColor:      true,
	}

	terraform.Init(t, terraformOptions)
	hostname := terraform.OutputRequired(t, terraformOptions, "app_service_url")

	client := &http.Client{Timeout: 15 * time.Second}
	response, err := client.Get("https://" + hostname)
	if err != nil {
		t.Fatalf("GET https://%s failed: %v", hostname, err)
	}
	defer response.Body.Close()

	if response.StatusCode != http.StatusOK {
		t.Fatalf("expected HTTP %d, got %d", http.StatusOK, response.StatusCode)
	}
}