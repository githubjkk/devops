# ⚡ 快速开始 (5分钟)

## 1️⃣ 前置检查 (1分钟)

```bash
# 检查Kubernetes集群
kubectl cluster-info

# 检查StorageClass
kubectl get storageclass | grep managed-nfs-storage

# 检查Ingress Controller  
kubectl get ns | grep ingress-nginx
```

✅ 如果上述命令都成功，继续下一步

---

## 2️⃣ 安装 (2分钟)

### Linux/Mac用户：
```bash
cd middleware-helm
bash install.sh
```

### Windows用户：
```powershell
cd middleware-helm
.\install.ps1
```

### 手动安装：
```bash
helm install middleware ./middleware-helm -n default
```

---

## 3️⃣ 等待部署完成 (1-2分钟)

```bash
# 监视Pod启动
kubectl get pods -n default -w

# 按Ctrl+C停止监视
```

✅ 所有Pod都显示 `Running` 状态时，部署完成

---

## 4️⃣ 验证部署 (1分钟)

```bash
# 运行验证脚本
bash verify.sh default
```

或者手动检查：
```bash
# 查看所有服务
kubectl get svc -n default | grep -E 'mysql|nacos|seata|rabbitmq|redis'

# 查看Ingress
kubectl get ingress -n default
```

---

## 5️⃣ 访问服务

### Nacos控制台
```bash
# 方式1: 端口转发（推荐）
kubectl port-forward service/nacos 8848:8848 -n default

# 然后访问浏览器: http://localhost:8848/nacos
# 用户名/密码: nacos / nacos
```

### RabbitMQ管理界面
```bash
# 端口转发
kubectl port-forward service/rabbitmq 15672:15672 -n default

# 然后访问浏览器: http://localhost:15672
# 用户名/密码: guest / guest
```

### MySQL连接
```bash
# 端口转发
kubectl port-forward service/mysql 3306:3306 -n default

# 然后用MySQL客户端连接
mysql -h 127.0.0.1 -u root -p'root123456'
```

### Redis连接
```bash
# 端口转发
kubectl port-forward service/redis 6379:6379 -n default

# 然后用redis-cli连接
redis-cli -h 127.0.0.1 -p 6379
```

---

## 📊 检查部署状态

```bash
# 查看Pod详细状态
kubectl get pods -n default -o wide

# 查看Pod日志
kubectl logs deployment/mysql -n default
kubectl logs deployment/nacos -n default
kubectl logs deployment/seata -n default
kubectl logs deployment/rabbitmq -n default
kubectl logs deployment/redis -n default

# 查看资源使用
kubectl top pods -n default
```

---

## 🔧 常见命令

```bash
# 查看Helm部署
helm list -n default

# 查看配置
helm get values middleware -n default

# 升级部署
helm upgrade middleware ./middleware-helm -n default

# 卸载部署
helm uninstall middleware -n default

# 重启服务
kubectl rollout restart deployment/nacos -n default
```

---

## 📚 文档导航

| 文档 | 内容 |
|-----|------|
| [README.md](README.md) | 详细使用指南 |
| [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) | 部署指南和故障排查 |
| [CONFIG_DETAILS.md](CONFIG_DETAILS.md) | 各中间件配置详解 |
| [COMMANDS.md](COMMANDS.md) | 常用命令速查 |
| [STRUCTURE.md](STRUCTURE.md) | 目录结构说明 |

---

## ⚠️ 常见问题

### Q: Pod一直是Pending状态
**A:** 检查StorageClass：
```bash
kubectl get storageclass
# 如果没有managed-nfs-storage，需要先安装NFS provisioner
```

### Q: MySQL无法连接
**A:** 检查MySQL是否在运行：
```bash
kubectl logs deployment/mysql -n default --tail=50
# 等待MySQL完全启动（2-3分钟）
```

### Q: Nacos显示数据库连接失败
**A:** 等待MySQL initContainer初始化完成：
```bash
kubectl describe pod deployment/nacos -n default | grep -A 5 "Init Containers"
```

### Q: 如何修改配置
**A:** 编辑values.yaml后升级：
```bash
helm upgrade middleware ./middleware-helm -n default -f values.yaml
```

### Q: 如何删除所有数据重新开始
**A:** 
```bash
# 卸载
helm uninstall middleware -n default

# 删除PVC（谨慎！会删除所有数据）
kubectl delete pvc --all -n default

# 重新安装
helm install middleware ./middleware-helm -n default
```

---

## 🚀 下一步

1. **阅读完整文档**: 了解更多功能和配置
2. **部署生产环境**: 修改resources和副本数
3. **集成应用**: 在您的微服务中使用这些中间件
4. **监控告警**: 配置Prometheus监控

---

## 💡 快速提示

```bash
# 监视所有Pod
watch kubectl get pods -n default

# 跟踪Nacos日志
kubectl logs -f deployment/nacos -n default

# 进入Pod调试
kubectl exec -it deployment/mysql -n default -- bash

# 查看最近事件
kubectl get events -n default --sort-by='.lastTimestamp' | tail -10
```

---

## 🆘 需要帮助？

如果遇到问题：

1. 查看 [COMMANDS.md](COMMANDS.md) 中的故障排查部分
2. 查看相关Pod的日志
3. 检查Kubernetes事件：`kubectl get events -n default`
4. 查看详细的 [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)

---

**现在你已经准备好了！开始使用中间件Helm部署吧！** 🎉

下一步：`bash install.sh` 或 `.\install.ps1`
