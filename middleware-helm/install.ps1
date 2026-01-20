# 快速安装脚本 (Windows PowerShell版本)
# 用法: .\install.ps1 -Namespace default -ReleaseName middleware

param (
    [string]$Namespace = "default",
    [string]$ReleaseName = "middleware"
)

$HelmDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "==========================================" -ForegroundColor Green
Write-Host "微服务中间件Helm快速安装" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host "Namespace: $Namespace"
Write-Host "Release Name: $ReleaseName"
Write-Host ""

# 检查Helm是否已安装
if (-not (Get-Command helm -ErrorAction SilentlyContinue)) {
    Write-Host "❌ Helm未安装，请先安装Helm" -ForegroundColor Red
    exit 1
}

# 检查kubectl是否已安装
if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
    Write-Host "❌ kubectl未安装，请先安装kubectl" -ForegroundColor Red
    exit 1
}

# 创建namespace
Write-Host "📦 创建namespace..." -ForegroundColor Cyan
kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f -

# 检查StorageClass
Write-Host "🔍 检查managed-nfs-storage StorageClass..." -ForegroundColor Cyan
$scExists = kubectl get sc managed-nfs-storage -ErrorAction SilentlyContinue
if (-not $scExists) {
    Write-Host "⚠️  警告: managed-nfs-storage StorageClass不存在" -ForegroundColor Yellow
    Write-Host "请先安装NFS provisioner，或修改values.yaml中的storageClassName" -ForegroundColor Yellow
}

# 检查Ingress Controller
Write-Host "🔍 检查ingress-nginx..." -ForegroundColor Cyan
$ingressExists = kubectl get ns ingress-nginx -ErrorAction SilentlyContinue
if (-not $ingressExists) {
    Write-Host "⚠️  警告: ingress-nginx namespace不存在" -ForegroundColor Yellow
    Write-Host "请先安装ingress-nginx，或禁用Ingress" -ForegroundColor Yellow
}

# 执行Helm install
Write-Host ""
Write-Host "🚀 执行Helm install..." -ForegroundColor Cyan
helm install $ReleaseName "$HelmDir" -n $Namespace

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✅ 安装成功！" -ForegroundColor Green
    Write-Host ""
    Write-Host "后续操作:" -ForegroundColor Green
    Write-Host "1. 等待Pod启动:"
    Write-Host "   kubectl get pods -n $Namespace -w"
    Write-Host ""
    Write-Host "2. 查看Services:"
    Write-Host "   kubectl get svc -n $Namespace"
    Write-Host ""
    Write-Host "3. 查看Ingress:"
    Write-Host "   kubectl get ingress -n $Namespace"
    Write-Host ""
    Write-Host "4. 访问Nacos:"
    Write-Host "   http://nacos.local/nacos"
    Write-Host "   (需要在hosts文件中添加: 127.0.0.1 nacos.local)"
    Write-Host ""
    Write-Host "5. 升级部署:"
    Write-Host "   helm upgrade $ReleaseName '$HelmDir' -n $Namespace"
    Write-Host ""
    Write-Host "6. 卸载部署:"
    Write-Host "   helm uninstall $ReleaseName -n $Namespace"
} else {
    Write-Host ""
    Write-Host "❌ 安装失败，请查看错误信息" -ForegroundColor Red
    exit 1
}
