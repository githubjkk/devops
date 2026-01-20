#!/bin/bash
# 验证部署脚本
# 用法: bash verify.sh [namespace]

NAMESPACE=${1:-default}

echo "=========================================="
echo "验证微服务中间件部署状态"
echo "=========================================="
echo ""

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 检查Pods
echo "📦 检查Pod状态..."
echo "---"
kubectl get pods -n $NAMESPACE | grep -E 'mysql|nacos|seata|rabbitmq|redis'
echo ""

# 检查Services
echo "🔗 检查Service状态..."
echo "---"
kubectl get svc -n $NAMESPACE | grep -E 'mysql|nacos|seata|rabbitmq|redis'
echo ""

# 检查Ingress
echo "🌐 检查Ingress状态..."
echo "---"
kubectl get ingress -n $NAMESPACE
echo ""

# 检查PVC
echo "💾 检查存储卷状态..."
echo "---"
kubectl get pvc -n $NAMESPACE
echo ""

# 验证MySQL连接
echo "🔍 验证MySQL连接..."
echo "---"
kubectl exec -it deployment/mysql -n $NAMESPACE -- mysql -u root -p'root123456' -e "SELECT 'MySQL OK' as status;" 2>/dev/null
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ MySQL 连接成功${NC}"
else
    echo -e "${RED}❌ MySQL 连接失败${NC}"
fi
echo ""

# 验证Nacos
echo "🔍 验证Nacos健康状态..."
echo "---"
NACOS_POD=$(kubectl get pod -n $NAMESPACE -l app=nacos -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -n "$NACOS_POD" ]; then
    kubectl exec -it $NACOS_POD -n $NAMESPACE -- curl -s http://localhost:8848/nacos/v1/console/health/readiness 2>/dev/null | grep -q "UP"
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Nacos 运行正常${NC}"
    else
        echo -e "${YELLOW}⚠️  Nacos 正在启动...${NC}"
    fi
else
    echo -e "${RED}❌ Nacos Pod未启动${NC}"
fi
echo ""

# 验证Redis
echo "🔍 验证Redis连接..."
echo "---"
kubectl exec -it deployment/redis -n $NAMESPACE -- redis-cli ping 2>/dev/null
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Redis 连接成功${NC}"
else
    echo -e "${RED}❌ Redis 连接失败${NC}"
fi
echo ""

# 验证RabbitMQ
echo "🔍 验证RabbitMQ连接..."
echo "---"
RABBITMQ_POD=$(kubectl get pod -n $NAMESPACE -l app=rabbitmq -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -n "$RABBITMQ_POD" ]; then
    kubectl exec -it $RABBITMQ_POD -n $NAMESPACE -- rabbitmq-diagnostics -q ping 2>/dev/null
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ RabbitMQ 运行正常${NC}"
    else
        echo -e "${YELLOW}⚠️  RabbitMQ 正在启动...${NC}"
    fi
else
    echo -e "${RED}❌ RabbitMQ Pod未启动${NC}"
fi
echo ""

# 验证Seata
echo "🔍 验证Seata连接..."
echo "---"
SEATA_POD=$(kubectl get pod -n $NAMESPACE -l app=seata -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -n "$SEATA_POD" ]; then
    kubectl exec -it $SEATA_POD -n $NAMESPACE -- nc -zv localhost 8091 2>&1 | grep -q "succeeded"
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Seata 运行正常${NC}"
    else
        echo -e "${YELLOW}⚠️  Seata 正在启动...${NC}"
    fi
else
    echo -e "${RED}❌ Seata Pod未启动${NC}"
fi
echo ""

echo "=========================================="
echo "验证完成"
echo "=========================================="
