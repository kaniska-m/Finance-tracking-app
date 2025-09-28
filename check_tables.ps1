# =====================================================
# PowerShell Script to Check Database Tables
# Personal Finance Tracker - Table Verification
# =====================================================

param(
    [string]$DatabaseHost = "localhost",
    [string]$DatabasePort = "5432", 
    [string]$DatabaseName = "personal_finance_tracker",
    [string]$DatabaseUser = "finance_user",
    [string]$DatabasePassword,
    [switch]$PromptForPassword = $false
)

Write-Host "=================================================" -ForegroundColor Green
Write-Host "PERSONAL FINANCE TRACKER - TABLE VERIFICATION" -ForegroundColor Green  
Write-Host "=================================================" -ForegroundColor Green
Write-Host ""

# Function to check if psql is available
function Test-PostgreSQLClient {
    try {
        $null = Get-Command psql -ErrorAction Stop
        Write-Host "✅ PostgreSQL client (psql) found" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Host "❌ PostgreSQL client (psql) not found in PATH" -ForegroundColor Red
        Write-Host "Please install PostgreSQL or add psql to your PATH" -ForegroundColor Yellow
        return $false
    }
}

# Function to test database connection
function Test-DatabaseConnection {
    param(
        [string]$Host,
        [string]$Port,
        [string]$Database,
        [string]$User,
        [string]$Password
    )
    
    Write-Host "Testing database connection..." -ForegroundColor Yellow
    
    $env:PGPASSWORD = $Password
    $testQuery = "SELECT 1;"
    
    try {
        $result = psql -h $Host -p $Port -d $Database -U $User -c $testQuery -t -q 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Database connection successful" -ForegroundColor Green
            return $true
        }
        else {
            Write-Host "❌ Database connection failed" -ForegroundColor Red
            return $false
        }
    }
    catch {
        Write-Host "❌ Database connection failed: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
    finally {
        Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
    }
}

# Main script execution
try {
    # Check if PostgreSQL client is available
    if (-not (Test-PostgreSQLClient)) {
        exit 1
    }

    # Get password if not provided
    if ([string]::IsNullOrEmpty($DatabasePassword) -or $PromptForPassword) {
        $SecurePassword = Read-Host "Enter database password for user '$DatabaseUser'" -AsSecureString
        $DatabasePassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecurePassword))
    }

    # Display connection details
    Write-Host "Connection Details:" -ForegroundColor Cyan
    Write-Host "  Host: $DatabaseHost"
    Write-Host "  Port: $DatabasePort"
    Write-Host "  Database: $DatabaseName"
    Write-Host "  User: $DatabaseUser"
    Write-Host ""

    # Test connection
    if (-not (Test-DatabaseConnection -Host $DatabaseHost -Port $DatabasePort -Database $DatabaseName -User $DatabaseUser -Password $DatabasePassword)) {
        Write-Host "Cannot proceed without valid database connection" -ForegroundColor Red
        exit 1
    }

    # Get the script directory
    $ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    $SqlScriptPath = Join-Path $ScriptDir "check_all_tables.sql"

    # Check if SQL script exists
    if (-not (Test-Path $SqlScriptPath)) {
        Write-Host "❌ SQL script not found: $SqlScriptPath" -ForegroundColor Red
        Write-Host "Please ensure check_all_tables.sql is in the same directory as this script" -ForegroundColor Yellow
        exit 1
    }

    Write-Host "📋 Running table verification script..." -ForegroundColor Yellow
    Write-Host "Script: $SqlScriptPath" -ForegroundColor Gray
    Write-Host ""

    # Set environment variable for password
    $env:PGPASSWORD = $DatabasePassword

    # Run the SQL script
    psql -h $DatabaseHost -p $Port $DatabasePort -d $DatabaseName -U $DatabaseUser -f $SqlScriptPath

    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Table verification completed successfully" -ForegroundColor Green
    }
    else {
        Write-Host ""
        Write-Host "❌ Table verification completed with errors (Exit code: $LASTEXITCODE)" -ForegroundColor Red
    }

}
catch {
    Write-Host "❌ An error occurred: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
finally {
    # Clean up environment variable
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
}

Write-Host ""
Write-Host "=================================================" -ForegroundColor Green
Write-Host "TABLE VERIFICATION SCRIPT COMPLETE" -ForegroundColor Green
Write-Host "=================================================" -ForegroundColor Green
Write-Host ""
Write-Host "💡 Tips:" -ForegroundColor Cyan
Write-Host "  • Review the output above for any issues"
Write-Host "  • Check for orphaned records or missing constraints"
Write-Host "  • Verify all expected tables are present"
Write-Host "  • Look for any foreign key violations"
Write-Host ""
Write-Host "Usage examples:" -ForegroundColor Yellow
Write-Host "  .\check_tables.ps1 -PromptForPassword"
Write-Host "  .\check_tables.ps1 -DatabaseHost 'myserver.com' -DatabaseUser 'myuser' -PromptForPassword"
Write-Host ""