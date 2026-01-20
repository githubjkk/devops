#!/bin/bash
# 快速安装脚本
# 用法: bash install.sh [namespace] [release-name]

NAMESPACE=${1:-default}
RELEASE_NAME=${2:-middleware}
HELM_DIR=$(cd "$(dirname "$0")" && pwd)

echo "=========================================="
echo "微服务中间件Helm快速安装"
echo "=========================================="
echo "Namespace: $NAMESPACE"
echo "Release Name: $RELEASE_NAME"
echo ""

# 检查Helm是否已安装
if ! command -v helm &> /dev/null; then
    echo "❌ Helm未安装，请先安装Helm"
    exit 1
fi

# 检查kubectl是否已安装
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl未安装，请先安装kubectl"
    exit 1
fi

# 创建namespace
echo "📦 创建namespace..."
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

# 检查StorageClass
echo "🔍 检查managed-nfs-storage StorageClass..."
if ! kubectl get sc managed-nfs-storage &> /dev/null; then
    echo "⚠️  警告: managed-nfs-storage StorageClass不存在"
    echo "请先安装NFS provisioner，或修改values.yaml中的storageClassName"
fi

# 检查Ingress Controller
echo "🔍 检查ingress-nginx..."
if ! kubectl get ns ingress-nginx &> /dev/null; then
    echo "⚠️  警告: ingress-nginx namespace不存在"
    echo "请先安装ingress-nginx，或禁用Ingress"
fi

# 执行Helm install
echo ""
echo "🚀 执行Helm install..."
helm install $RELEASE_NAME "$HELM_DIR" -n $NAMESPACE

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ 安装成功！"
    echo ""
    echo "后续操作:"
    echo "1. 等待Pod启动:"
    echo "   kubectl get pods -n $NAMESPACE -w"
    echo ""
    echo "2. 查看Services:"
    echo "   kubectl get svc -n $NAMESPACE"
    echo ""
    echo "3. 查看Ingress:"
    echo "   kubectl get ingress -n $NAMESPACE"
    echo ""
    echo "4. 访问Nacos:"
    echo "   http://nacos.local/nacos"
    echo "   (需要在hosts文件中添加: 127.0.0.1 nacos.local)"
    echo ""
    echo "5. 升级部署:"
    echo "   helm upgrade $RELEASE_NAME \"$HELM_DIR\" -n $NAMESPACE"
    echo ""
    echo "6. 卸载部署:"
    echo "   helm uninstall $RELEASE_NAME -n $NAMESPACE"
else
    echo ""
    echo "❌ 安装失败，请查看错误信息"
    exit 1
fi
