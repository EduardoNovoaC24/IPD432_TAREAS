param([string]$VivadoBin='C:\AMDDesignTools\2025.2\Vivado\bin',[string]$WorkDir,
 [switch]$RealIP,[string]$Project)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if(!$WorkDir){throw 'Specify -WorkDir outside deliverable folder'}
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
Push-Location $WorkDir
try {
 if($RealIP){
   if(!$Project){throw 'Specify -Project for generated-IP simulation'}
   & "$VivadoBin\vivado.bat" -mode batch -source "$root\scripts\sim_ip.tcl" -tclargs $Project
   if($LASTEXITCODE){throw 'Vivado IP simulation failed'}
 } else {
   $rtl=@('protocol_pkg','uart_rx','uart_tx','command_decoder','sqrt_restoring','processing_core','display_decimal','bram_controller','communication_controller','device_core') | ForEach-Object {"$root\rtl\$_.sv"}
   & "$VivadoBin\xvlog.bat" -sv @rtl "$root\sim\vector_bram_model.sv" "$root\sim\tb_uart.sv" "$root\sim\tb_bram.sv" "$root\sim\tb_integration.sv" "$root\sim\tb_processing.sv" "$root\sim\tb_display.sv"
   if($LASTEXITCODE){throw 'xvlog failed'}
   foreach($test in @('tb_uart','tb_bram','tb_processing','tb_display','tb_integration')){
     & "$VivadoBin\xelab.bat" $test -s $test
     if($LASTEXITCODE){throw "xelab $test failed"}
     & "$VivadoBin\xsim.bat" $test -runall -log "$test.log"
     if($LASTEXITCODE -or !(Select-String -LiteralPath "$test.log" -Pattern 'PASS ' -Quiet)){throw "$test failed"}
   }
 }
} finally {Pop-Location}
