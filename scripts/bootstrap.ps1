param(
    [Parameter(Mandatory)][string]$RepoUrl,
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9._/-]*$')][string]$Branch = 'main'
)
$ErrorActionPreference = 'Stop'
if ($RepoUrl -notmatch '^https://[^\s]+$') {
    throw 'Especifica la URL HTTPS de tu repositorio Git.'
}

kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
if ($LASTEXITCODE) { throw 'No se pudo preparar el namespace argocd.' }

$install = 'https://raw.githubusercontent.com/argoproj/argo-cd/v3.5.9/manifests/install.yaml'
kubectl apply -n argocd --server-side --force-conflicts -f $install
if ($LASTEXITCODE) { throw 'No se pudo instalar Argo CD.' }

kubectl wait --for=condition=Established crd/applications.argoproj.io --timeout=120s
if ($LASTEXITCODE) { throw 'El CRD Application no quedó disponible.' }

# Las cadenas JSON son escalares válidos en YAML y protegen la URL y la rama al sustituirlas.
$template = Get-Content -Raw (Join-Path $PSScriptRoot '../gitops/application.yaml')
$template.Replace('__REPO_URL__', (ConvertTo-Json -InputObject $RepoUrl -Compress)).Replace('__BRANCH__', (ConvertTo-Json -InputObject $Branch -Compress)) |
    kubectl apply -f -
if ($LASTEXITCODE) { throw 'No se pudo registrar la aplicación en Argo CD.' }
