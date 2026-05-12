# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build Commands

**From Clarion IDE (recommended):**
1. Open Clarion 11
2. File → Open → `UploadUI_C11.sln` (or `Upload_C11.sln` for console version)
3. Build → Build Solution (`F7`)

**From command line:**
```powershell
# Batch script (simplest)
.\CompileUploadUI.bat

# MSBuild direct
& "C:\Windows\Microsoft.NET\Framework\v4.0.30319\MSBuild.exe" UploadUI.cwproj /p:Configuration=Debug /p:ClarionBinPath="C:\Clarion11\Bin"
```

**Run:**
```powershell
.\UploadUI.exe   # GUI version (recommended)
.\Upload.exe     # Console version
```

## Architecture

This is a **Clarion 11** project. All logic lives in `.clw` source files. The build system uses MSBuild with Clarion targets via `.cwproj` project files.

### Projects

| Solution file | Main source | Output | Purpose |
|---|---|---|---|
| `UploadUI_C11.sln` | `UploadUI.clw` | `UploadUI.exe` | GUI file uploader |
| `Upload_C11.sln` | `PostFIle.clw` | `PostFIle.exe` | Console prototype |

### Key Dependencies

All Clarion projects use these via `PRAGMA` + `INCLUDE`:
- **libcurl** (`libcurl.clw` / `libcurl.inc`) — HTTP client. Classes: `TCurlClass` (simple), `TCurlHttpClass` (multipart/form, headers)
- **jFiles** (`jFiles.clw` / `jFiles.inc`) — JSON parsing. Class: `JSONClass`. Use `json.GetValueByName('key')` to extract fields.
- **StringTheory** (`StringTheory.inc`) — used in `SendEmailAzure.clw` for base64 encoding

Runtime DLLs must be co-located with the `.exe`: `libcurl.dll`, `libssl-1_1.dll`, `libcrypto-1_1.dll`, `ClaRUN.dll`.

### Module Map

`UploadUI.clw` is the primary module. Its `MAP` declares all procedures in the program:

- `MainWindow()` — ACCEPT loop, event dispatch, GUI state
- `DoUpload()` — builds multipart form, calls `curl.FormPost()`, reads response, parses JSON `url` field
- `ReadResponseFile(pFileName)` — reads `upload_response.txt` via `curl::GetFileContents()` with manual fallback
- `GetMimeType(pFileName)` — extension → MIME type mapping
- `BuildBlobUrl(pContainer, pBlobName, pMinutes)` → URL-encodes blobName, builds full endpoint URL
- `UrlEncode(pText)` — RFC 3986 encoding (manual, character by character)
- `ReadBlobUrl(pBlobUrl)` — GET request, returns raw JSON string
- `ParseBlobResponse(pJsonResponse)` — parses JSON and returns formatted string with blob metadata

### Standalone Feature Modules

These are self-contained programs (each has its own `PROGRAM` entry point and can compile independently):

- **`SendEmailAzure.clw`** — POST JSON body to Azure Logic Apps HTTP trigger; supports multiple recipients, CC, reply-to, base64 file attachments (`StringTheory`), plain-text-to-HTML conversion
- **`SendToWhatsApp.clw`** — two-step: multipart POST to upload file to Azure Blob Storage, then POST JSON with resulting SAS URL to a WhatsApp own-service API
- **`HealthCheck.clw`** — GET `http://localhost:8085/health`; parses nested JSON (`ok` + `sql.connected`) using `json.GetByName()` for sub-objects
- **`ViewImageFromURL.clw`** — downloads image from HTTPS URL to temp file via `curl.ReadFile()`; supports optional Basic Auth (`curl.SetUserPwd()`); displays in Clarion `IMAGE` control; cleans up temp file on close
- **`ReadBlobExample.clw`** — standalone example of `BuildBlobUrl` + `ReadBlobUrl` + `ParseBlobResponse`
- **`TestConnectivity.clw`**, **`TestBlobWithIP.clw`**, **`TestDirectIP.clw`**, **`TestEmailDiagnostic.clw`**, **`TestMultipleConfigs.clw`**, **`TestSimple.clw`**, **`TestWhatsAppService.clw`** — diagnostic programs for firewall, SSL, and connectivity debugging

### Backend API (localhost:8085)

The Clarion programs are clients for a local HTTP service. Key endpoints:

| Endpoint | Method | Purpose |
|---|---|---|
| `/upload?container=X&path=Y` | POST multipart | Upload file; returns JSON `{ url, ... }` |
| `/blob/read-url?container=X&blobName=Y&minutes=Z` | GET | Get SAS read URL; returns JSON `{ ok, readUrl, expiresOn, ... }` |

### libcurl Usage Pattern

```clarion
curl    TCurlHttpClass
res     CURLcode

curl.Init()
curl.SetSSLVerifyPeer(0)        ! disable SSL peer verify (dev/local)
curl.SetSSLVerifyHost(FALSE)    ! disable SSL host verify
curl.SetSSLVersion(CURL_SSLVERSION_DEFAULT)
curl.SetOpt(CURLOPT_CONNECTTIMEOUT, 30)
curl.SetOpt(CURLOPT_TIMEOUT, 60)

! POST multipart form
formcode = curl.FormAdd('field', 'value')
formcode = curl.FormAddFile('file', CLIP(filePath), 'application/pdf')
res = curl.FormPost(CLIP(url), 'response.txt')
curl.FormFree()

! GET → response into STRING variable
curl.SetHttpGET(TRUE)
res = curl.SendRequestStr(CLIP(url), '', ResponseText)

! GET → download binary to disk (images, PDFs)
res = curl.ReadFile(CLIP(url), CLIP(localFilePath))

! Basic Auth (before ReadFile or SendRequestStr)
curl.SetUserPwd(pUser, pPassword)

curl.Cleanup()
```

#### Nested JSON (sub-objects)

```clarion
! Access json.GetByName() for nested objects, e.g. { "sql": { "connected": true } }
jsonSql &= json.GetByName('sql')
IF NOT jsonSql &= NULL
  ConnectedValue = jsonSql.GetValueByName('connected')
END
```

### JSON Parsing Pattern

```clarion
json    JSONClass
str     &STRING

str &= NEW STRING(SIZE(JsonResponse))
str = JsonResponse
json.Start()
json.SetTagCase(jf:CaseAsIs)   ! preserve key casing
json.LoadString(str)

value = json.GetValueByName('key')

DISPOSE(str)
```

## Firewall Note

Windows Firewall blocks outbound libcurl connections by default. If you get `CURLE_COULDNT_CONNECT (6)` or `CURLE_COULDNT_RESOLVE_HOST`, run in PowerShell as admin:

```powershell
New-NetFirewallRule -DisplayName "Clarion 11 - Desarrollo" `
  -Direction Outbound -Program "C:\Clarion11\*" `
  -Action Allow -Profile Any
```

Or use `CreateFirewallRule.ps1` (already in this directory).
