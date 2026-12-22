param(
  [Parameter(Mandatory = $true)][string]$Exe,
  [Parameter(Mandatory = $true)][string]$Tag,
  [string]$Dir = (Join-Path $PSScriptRoot '..\output\sm75-smoke-0526')
)
$ErrorActionPreference = 'Continue'
if (-not $env:TELA_MODELS) { $env:TELA_MODELS = 'D:\Comfy-Desktop\ComfyUI-Shared\models' }
$env:TELA_OFFLINE = '1'
$prompt = 'portrait of an elderly lighthouse keeper, weathered face, grey beard, soft morning light, 85mm lens'

function Run($name, [string[]]$args2) {
  Write-Host "== $Tag/$name"
  $out = & $Exe @args2 2>&1
  $out | Out-File -Encoding utf8 "$Dir\$Tag-$name.log"
  $exit = $LASTEXITCODE
  $line = ($out | Select-String -Pattern '^\[tela:perf\]' | Select-Object -Last 1)
  $peak = if ($line -match 'peak_vram=(\S+)') { $matches[1] } else { '?' }
  $dit  = if ($line -match 'dit=([0-9.]+)s')  { $matches[1] + 's' } else { '?' }
  $enc  = if ($line -match 'enc=([0-9.]+)s')  { $matches[1] + 's' } else { '?' }
  $tot  = if ($line -match 'total=([0-9.]+)s'){ $matches[1] + 's' } else { '?' }
  $err  = ($out | Select-String -Pattern 'tela: (?!warning)' | Select-Object -First 3) -join ' | '
  Write-Host ("   exit={0} dit={1} enc={2} total={3} peak_vram={4}" -f $exit, $dit, $enc, $tot, $peak)
  if ($err) { Write-Host ("   ERR: " + $err) }
  return $exit
}

$results = @{}
$results['doctor'] = Run 'doctor' @('doctor')
$results['i1-cold'] = Run 'i1-cold' @('render','--checkpoint','minimax-h3-image-int4.safetensors','--quant','dit=w4a8','--lora','none','--image-vae','auto','--frames','1','--size','704x704','--seed','42','--audio','none','--preview','off','--prompt',$prompt,'-o',"$Dir\$Tag-i1_cold.png")
$results['i2-warm'] = Run 'i2-warm' @('render','--checkpoint','minimax-h3-image-int4.safetensors','--quant','dit=w4a8','--lora','none','--image-vae','auto','--frames','1','--size','704x704','--seed','42','--audio','none','--preview','off','--prompt',$prompt,'-o',"$Dir\$Tag-i2_warm.png")
$results['v1-6step'] = Run 'v1-6step' @('render','--checkpoint','minimax-h3-ref2va-int4.safetensors','--quant','dit=w4a8','--lora','none','--image-vae','auto','--frames','25','--size','0.5mp','--seed','7','--audio','none','--preview','off','--prompt','a corgi running through tall grass at golden hour','-o',"$Dir\$Tag-v1_6step.mp4")
$results.GetEnumerator() | ForEach-Object { "$Tag $($_.Key) exit=$($_.Value)" } | Out-File -Encoding utf8 "$Dir\$Tag-summary.txt"
"== $Tag done: $(($results.Values | Where-Object { $_ -eq 0 }).Count)/$($results.Count) exit=0"
