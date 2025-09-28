# =====================================================
# PowerShell Script to Run All SQL Files
# Personal Finance Tracker Database Setup
# =====================================================

param(
    [string]$DatabaseHost = "localhost",
    [string]$DatabasePort = "5432", 
    [string]$DatabaseName = "personal_finance_tracker",
    [string]$DatabaseUser = "finance_user",
    [string]$DatabasePassword,
    [switch]$PromptForPassword = $false,
    [switch]$SkipTests = $false,
    [switch]$OnlyTests = $false
)

Write-Host "=================================================" -ForegroundColor Green
Write-Host "PERSONAL FINANCE TRACKER - SQL FILE RUNNER" -ForegroundColor Green  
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

# Function to run SQL file
function Run-SqlFile {
    param(
        [string]$FilePath,
        [string]$Description,
        [string]$Host,
        [string]$Port,
        [string]$Database,
        [string]$User,
        [string]$Password
    )
    
    if (-not (Test-Path $FilePath)) {
        Write-Host "⚠️  Skipping: $Description" -ForegroundColor Yellow
        Write-Host "   File not found: $FilePath" -ForegroundColor Gray
        return $false
    }
    
    Write-Host "🔄 Running: $Description" -ForegroundColor Cyan
    Write-Host "   File: $FilePath" -ForegroundColor Gray
    
    $env:PGPASSWORD = $Password
    
    try {
        psql -h $Host -p $Port -d $Database -U $User -f $FilePath -v ON_ERROR_STOP=1
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Success: $Description" -ForegroundColor Green
            return $true
        }
        else {
            Write-Host "❌ Failed: $Description (Exit code: $LASTEXITCODE)" -ForegroundColor Red
            return $false
        }
    }
    catch {
        Write-Host "❌ Error running $Description`: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
    finally {
        Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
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
    
    $SuccessCount = 0
    $FailureCount = 0
    
    if ($OnlyTests) {
        Write-Host ""
        Write-Host "=== RUNNING TESTS ONLY ===" -ForegroundColor Magenta
        
        $TestFiles = @(
            @{Path = "$ScriptDir\sql\tests\test_all_functions.sql"; Description = "Function Tests"}
            @{Path = "$ScriptDir\sql\tests\test_business_rules.sql"; Description = "Business Rules Tests"}
            @{Path = "$ScriptDir\sql\tests\test_performance.sql"; Description = "Performance Tests"}
            @{Path = "$ScriptDir\sql\manual_testing.sql"; Description = "Manual Testing Queries"}
            @{Path = "$ScriptDir\sql\data_validation.sql"; Description = "Data Validation Checks"}
        )
        
        foreach ($file in $TestFiles) {
            if (Run-SqlFile -FilePath $file.Path -Description $file.Description -Host $DatabaseHost -Port $DatabasePort -Database $DatabaseName -User $DatabaseUser -Password $DatabasePassword) {
                $SuccessCount++
            } else {
                $FailureCount++
            }
            Write-Host ""
        }
    }
    else {
        # Define SQL files in execution order
        $SqlFiles = @(
            # Schema Creation (in dependency order)
            @{Path = "$ScriptDir\sql\schema\01_create_database.sql"; Description = "Database Creation"}
            @{Path = "$ScriptDir\sql\schema\02_create_tables.sql"; Description = "Table Creation"}
            @{Path = "$ScriptDir\sql\schema\03_create_indexes.sql"; Description = "Index Creation"}
            @{Path = "$ScriptDir\sql\schema\04_create_constraints.sql"; Description = "Constraint Creation"}
            
            # Stored Procedures
            @{Path = "$ScriptDir\sql\procedures\user_management.sql"; Description = "User Management Procedures"}
            @{Path = "$ScriptDir\sql\procedures\account_operations.sql"; Description = "Account Operations Procedures"}
            @{Path = "$ScriptDir\sql\procedures\transaction_operations.sql"; Description = "Transaction Operations Procedures"}
            @{Path = "$ScriptDir\sql\procedures\budget_management.sql"; Description = "Budget Management Procedures"}
            
            # Triggers
            @{Path = "$ScriptDir\sql\triggers\balance_triggers.sql"; Description = "Balance Update Triggers"}
            
            # Views
            @{Path = "$ScriptDir\sql\views\financial_reports.sql"; Description = "Financial Report Views"}
            @{Path = "$ScriptDir\sql\views\analytics_views.sql"; Description = "Analytics Views"}
            
            # Sample Data
            @{Path = "$ScriptDir\sql\sample_data\insert_sample_data.sql"; Description = "Sample Data Insertion"}
        )

        Write-Host ""
        Write-Host "=== RUNNING SCHEMA AND SETUP FILES ===" -ForegroundColor Magenta

        foreach ($file in $SqlFiles) {
            if (Run-SqlFile -FilePath $file.Path -Description $file.Description -Host $DatabaseHost -Port $DatabasePort -Database $DatabaseName -User $DatabaseUser -Password $DatabasePassword) {
                $SuccessCount++
            } else {
                $FailureCount++
                Write-Host "⚠️  Continuing with remaining files..." -ForegroundColor Yellow
            }
            Write-Host ""
        }

        # Run tests if not skipped
        if (-not $SkipTests) {
            Write-Host ""
            Write-Host "=== RUNNING TESTS ===" -ForegroundColor Magenta
            
            $TestFiles = @(
                @{Path = "$ScriptDir\sql\tests\test_all_functions.sql"; Description = "Function Tests"}
                @{Path = "$ScriptDir\sql\tests\test_business_rules.sql"; Description = "Business Rules Tests"}
                @{Path = "$ScriptDir\sql\tests\test_performance.sql"; Description = "Performance Tests"}
                @{Path = "$ScriptDir\sql\manual_testing.sql"; Description = "Manual Testing Queries"}
                @{Path = "$ScriptDir\sql\data_validation.sql"; Description = "Data Validation Checks"}
            )
            
            foreach ($file in $TestFiles) {
                if (Run-SqlFile -FilePath $file.Path -Description $file.Description -Host $DatabaseHost -Port $DatabasePort -Database $DatabaseName -User $DatabaseUser -Password $DatabasePassword) {
                    $SuccessCount++
                } else {
                    $FailureCount++
                }
                Write-Host ""
            }
        }
    }
    
    # Summary
    Write-Host ""
    Write-Host "=================================================" -ForegroundColor Green
    Write-Host "EXECUTION SUMMARY" -ForegroundColor Green
    Write-Host "=================================================" -ForegroundColor Green
    Write-Host "✅ Successful: $SuccessCount files" -ForegroundColor Green
    if ($FailureCount -gt 0) {
        Write-Host "❌ Failed: $FailureCount files" -ForegroundColor Red
    }
    Write-Host ""

}
catch {
    Write-Host "❌ An error occurred: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
finally {
    # Clean up environment variable
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
}

Write-Host "💡 Usage examples:" -ForegroundColor Yellow
Write-Host "  .\run_sql_files.ps1 -PromptForPassword"
Write-Host "  .\run_sql_files.ps1 -SkipTests -PromptForPassword"
Write-Host "  .\run_sql_files.ps1 -OnlyTests -PromptForPassword"
Write-Host "  .\run_sql_files.ps1 -DatabaseHost 'myserver.com' -PromptForPassword"
Write-Host ""