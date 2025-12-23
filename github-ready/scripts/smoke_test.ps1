param(
  [string]$BaseUrl = "http://localhost:8081",
  [string]$Username = "admin",
  [string]$Password = "admin123",
  [long]$BookId = 1
)

$ErrorActionPreference = "Stop"

function To-Json([object]$o) {
  return ($o | ConvertTo-Json -Depth 20)
}

function Post-Json([string]$Url, [object]$Obj, [hashtable]$Headers) {
  $json = ($Obj | ConvertTo-Json -Depth 20)
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
  return Invoke-RestMethod $Url -Method Post -ContentType "application/json; charset=utf-8" -Headers $Headers -Body $bytes
}

Write-Host "== 1) Login ==" -ForegroundColor Cyan
$login = Post-Json "$BaseUrl/api/auth/login" @{ username = $Username; password = $Password } @{}
if ($login.code -ne 200) { throw "Login failed: $($login.msg)" }
$token = $login.data.token
$headers = @{ Authorization = "Bearer $token" }
Write-Host "Token OK"

Write-Host "== 1.1) Create customer (fin_customer*) ==" -ForegroundColor Cyan
$cust = Post-Json "$BaseUrl/api/customers" @{
  type = "BUSINESS"
  name = "Customer-A"
  idNumber = ("ID-" + [Guid]::NewGuid().ToString("N").Substring(0, 10))
  creditLimit = 50000
  bank = "TESTBANK"
  accountNo = ("ACCT-" + [Guid]::NewGuid().ToString("N").Substring(0, 10))
} $headers
if ($cust.code -ne 200) { throw "Create customer failed: $($cust.msg)" }
Write-Host "CustomerId=$($cust.data.id)"

Write-Host "== 2) Create supplier (fin_supplier) ==" -ForegroundColor Cyan
$supplier = Post-Json "$BaseUrl/api/suppliers" @{
  name = "Supplier-A"
  creditLimit = 50000
  payTermDays = 30
  status = "ACTIVE"
} $headers
if ($supplier.code -ne 200) { throw "Create supplier failed: $($supplier.msg)" }
$supplierId = $supplier.data.id
Write-Host "SupplierId=$supplierId"

Write-Host "== 3) Create purchase order (fin_purchase_order) ==" -ForegroundColor Cyan
$po = Post-Json "$BaseUrl/api/purchase/orders" @{
    supplierId = $supplierId
    description = "PO smoke test"
    lines = @(
      @{ productName="cola"; quantity=10; price=3.5; taxRate=0.07 },
      @{ productName="chips"; quantity=5; price=6.0; taxRate=0.07 }
    )
  } $headers
if ($po.code -ne 200) { throw "Create PO failed: $($po.msg)" }
$poId = $po.data.id
Write-Host "PurchaseOrderId=$poId Total=$($po.data.totalAmount)"

Write-Host "== 3.1) Pay purchase order (fin_payment + gl_txn POSTED) ==" -ForegroundColor Cyan
$pay = Post-Json "$BaseUrl/api/payments" @{
  poId = $poId
  amount = 10
  method = "BANK"
  bankAccount = "TEST-ACCOUNT"
  remark = "smoke pay"
} $headers
if ($pay.code -ne 200) { throw "Create payment failed: $($pay.msg)" }
Write-Host "PaymentId=$($pay.data.id) Amount=$($pay.data.amount)"

Write-Host "== 4) List GL accounts (gl_account) ==" -ForegroundColor Cyan
$accounts = Invoke-RestMethod "$BaseUrl/api/gl/accounts?bookId=$BookId" -Headers $headers
if ($accounts.code -ne 200) { throw "List accounts failed: $($accounts.msg)" }
$acc = $accounts.data
Write-Host ("Accounts count=" + $acc.Count)

# pick a DR and CR account for demo (cash/bank as DR, revenue as CR)
$drAcc = ($acc | Where-Object { $_.code -eq "1001" } | Select-Object -First 1)
if (-not $drAcc) { $drAcc = ($acc | Select-Object -First 1) }
$crAcc = ($acc | Where-Object { $_.code -eq "5001" } | Select-Object -First 1)
if (-not $crAcc) { $crAcc = ($acc | Select-Object -Last 1) }

Write-Host "Use DR account: $($drAcc.code) id=$($drAcc.id) ; CR account: $($crAcc.code) id=$($crAcc.id)"

Write-Host "== 5) Create GL txn (gl_txn/gl_split) ==" -ForegroundColor Cyan
$txn = Post-Json "$BaseUrl/api/gl/txns" @{
  bookId = $BookId
  description = "GL smoke test"
  splits = @(
    @{ accountId = $drAcc.id; summary="cash in"; side="DR"; amount=100 },
    @{ accountId = $crAcc.id; summary="revenue"; side="CR"; amount=100 }
  )
} $headers
if ($txn.code -ne 200) { throw "Create GL txn failed: $($txn.msg)" }
$txnId = $txn.data.id
Write-Host "GlTxnId=$txnId Status=$($txn.data.status)"

Write-Host "== 6) Post GL txn ==" -ForegroundColor Cyan
$posted = Invoke-RestMethod "$BaseUrl/api/gl/txns/$txnId/post" -Method Post -Headers $headers
if ($posted.code -ne 200) { throw "Post GL txn failed: $($posted.msg)" }
Write-Host "Posted OK Status=$($posted.data.status)"

Write-Host "== 7) Bank reconciliation auto-match (fin_bank_statement/fin_enterprise_journal) ==" -ForegroundColor Cyan
$period = (Get-Date).ToString("yyyyMM")
$accountNo = "TEST-ACC-001"
$flowNo = ("FLOW-" + [Guid]::NewGuid().ToString("N").Substring(0, 10))

$bs = Post-Json "$BaseUrl/api/bank/statements" @{
  accountNo = $accountNo
  period = $period
  transactionDate = (Get-Date).ToString("s")
  bankFlowNo = $flowNo
  summary = "bank in"
  debit = 50
  credit = 0
} $headers
if ($bs.code -ne 200) { throw "Create bank statement failed: $($bs.msg)" }

$ej = Post-Json "$BaseUrl/api/bank/journals" @{
  accountNo = $accountNo
  voucherNo = $flowNo
  transactionDate = (Get-Date).ToString("s")
  summary = "bank in"
  type = "DEBIT"
  amount = 50
} $headers
if ($ej.code -ne 200) { throw "Create enterprise journal failed: $($ej.msg)" }

$recon = Invoke-RestMethod "$BaseUrl/api/bank/reconciliations/auto-match?period=$period&accountNo=$accountNo" -Method Post -Headers $headers
if ($recon.code -ne 200) { throw "Auto match failed: $($recon.msg)" }
Write-Host "ReconId=$($recon.data.reconciliationId) MatchRate=$($recon.data.matchRate) Matched=$($recon.data.matchedCount)"

Write-Host "== 8) Generate reports (IS/BS/CF) ==" -ForegroundColor Cyan
$bookId = $BookId
$maker = "smoke"
$is = Invoke-RestMethod "$BaseUrl/api/reports/is?bookId=$bookId&period=$period&maker=$maker" -Method Post -Headers $headers
if ($is.code -ne 200) { throw "Generate IS failed: $($is.msg)" }
$bs = Invoke-RestMethod "$BaseUrl/api/reports/bs?bookId=$bookId&period=$period&maker=$maker" -Method Post -Headers $headers
if ($bs.code -ne 200) { throw "Generate BS failed: $($bs.msg)" }
$cf = Invoke-RestMethod "$BaseUrl/api/reports/cf?bookId=$bookId&period=$period&maker=$maker" -Method Post -Headers $headers
if ($cf.code -ne 200) { throw "Generate CF failed: $($cf.msg)" }
Write-Host "Reports OK: IS(netProfit)=$($is.data.netProfit) BS(assets)=$($bs.data.assets) CF(operating)=$($cf.data.operatingFlow)"

Write-Host "== 9) Tax adjustment (submit -> approve -> apply) ==" -ForegroundColor Cyan
$tax = Post-Json "$BaseUrl/api/tax/adjustments" @{
  scope = "ALL"
  oldRate = 0.07
  newRate = 0.06
  effectiveDate = (Get-Date).ToString("s")
  reason = "smoke"
} $headers
if ($tax.code -ne 200) { throw "Create tax adjustment failed: $($tax.msg)" }
$taxId = $tax.data.id
$app = Invoke-RestMethod "$BaseUrl/api/tax/adjustments/$taxId/approve" -Method Post -Headers $headers
if ($app.code -ne 200) { throw "Approve tax adjustment failed: $($app.msg)" }
$eff = Invoke-RestMethod "$BaseUrl/api/tax/adjustments/$taxId/apply" -Method Post -Headers $headers
if ($eff.code -ne 200) { throw "Apply tax adjustment failed: $($eff.msg)" }
Write-Host "Tax OK: id=$taxId status=$($eff.data.status)"

Write-Host "== 10) HR salary (employee -> salary-info -> pay) ==" -ForegroundColor Cyan
$emp = Post-Json "$BaseUrl/api/hr/employees" @{
  name = "Emp-" + [Guid]::NewGuid().ToString("N").Substring(0, 6)
  department = "FIN"
  position = "Accountant"
  hireDate = (Get-Date).ToString("s")
} $headers
if ($emp.code -ne 200) { throw "Create employee failed: $($emp.msg)" }
$empId = $emp.data.id

$si = Post-Json "$BaseUrl/api/hr/salary-info" @{
  employeeId = $empId
  period = $period
  basicSalary = 10000
  bonus = 500
  deduction = 0
} $headers
if ($si.code -ne 200) { throw "Upsert salary info failed: $($si.msg)" }

$pay = Post-Json "$BaseUrl/api/hr/salary-payments" @{
  employeeId = $empId
  period = $period
  bankAccount = "TEST-ACCOUNT"
} $headers
if ($pay.code -ne 200) { throw "Pay salary failed: $($pay.msg)" }
Write-Host "HR OK: empId=$empId arrivalStatus=$($pay.data.arrivalStatus)"

Write-Host "== DONE ==" -ForegroundColor Green


