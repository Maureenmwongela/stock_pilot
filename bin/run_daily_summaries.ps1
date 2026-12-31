Set-Location "D:\RailsProjects\stock_pilot"

bundle exec ruby .\bin\check_daily_summaries

if ($LASTEXITCODE -ne 0) {
    exit 1
}