# windows-ssh-config-helper

Add a named entry to `%USERPROFILE%\.ssh\config` on Windows so you can connect
to a server with a short alias:

```powershell
ssh vps6
```

instead of the long form:

```powershell
ssh -i C:\path\to\key user@203.0.113.10 -p 22
```

## Usage

```powershell
# generate a key, append the Host block, and test the connection:
.\Add-SshHost.ps1 -Name vps6 -HostName 203.0.113.10 -User ubuntu -Test

# use an existing key, non-default port:
.\Add-SshHost.ps1 -Name vps6 -HostName 203.0.113.10 -User root -Port 2222 -IdentityFile "$HOME\.ssh\mykey"

# preview only, write nothing:
.\Add-SshHost.ps1 -Name vps6 -HostName 203.0.113.10 -DryRun
```

The script:

- generates `~/.ssh/<Name>_ed25519` if you do not pass `-IdentityFile`
  (and prints the `.pub` key to add on the server / provider panel)
- backs up the existing config to `config.bak-yyyyMMdd-HHmmss` before editing
- refuses to overwrite a `Host` entry that already exists
- inserts the new block before a trailing `Host *` block when present

Execution policy: if PowerShell blocks the script, run once:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

## Türkçe özet

Windows'ta `~/.ssh/config` dosyasına isimli Host kaydı ekler; sonra
`ssh vps6` yazarak bağlanırsın. Anahtar yoksa ed25519 anahtarı üretir,
config'in yedeğini alır, aynı isimli kayıt varsa üzerine yazmaz.

## License

MIT
