# Fenetre de saisie masquee de la cle Groq, appelee par installer-cle-secours.sh (2026-12-10).
# Ecrit la cle sur la sortie standard (captee par le script, jamais affichee). ASCII seulement (PowerShell 5.1).
Add-Type -AssemblyName System.Windows.Forms
$f = New-Object Windows.Forms.Form -Property @{
    Text = 'Cle Groq - relais des agents'; Width = 540; Height = 170; TopMost = $true
    StartPosition = 'CenterScreen'; FormBorderStyle = 'FixedDialog'; MaximizeBox = $false; MinimizeBox = $false }
$l = New-Object Windows.Forms.Label -Property @{
    Text = 'Colle ta cle Groq (elle commence par gsk_), puis clique sur Installer.'; Left = 12; Top = 14; Width = 500 }
$t = New-Object Windows.Forms.TextBox -Property @{ Left = 12; Top = 42; Width = 500; UseSystemPasswordChar = $true }
$ok = New-Object Windows.Forms.Button -Property @{ Text = 'Installer'; Left = 336; Top = 82; Width = 85; DialogResult = 'OK' }
$an = New-Object Windows.Forms.Button -Property @{ Text = 'Annuler'; Left = 427; Top = 82; Width = 85; DialogResult = 'Cancel' }
$f.Controls.AddRange(@($l, $t, $ok, $an))
$f.AcceptButton = $ok
$f.CancelButton = $an
$f.Add_Shown({ $f.Activate(); $t.Focus() })
if ($f.ShowDialog() -eq 'OK') { [Console]::Out.Write($t.Text.Trim()) }
