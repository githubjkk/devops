# 快速命令参考
# 保存此文件方便快速查阅

## 🚀 基本命令

### 安装
bash install.sh [namespace] [release-name]
helm install middleware ./middleware-helm -n default

### 升级
helm upgrade middleware ./middleware-helm -n default
helm upgrade middleware ./middleware-helm -n default -f custom-values.yaml

### 卸载
helm uninstall middleware -n default

### 验证
bash verify.sh [namespace]

## 📊 查看状态

### 查看所有资源
kubectl get all -n default -l app=middleware

### 查看Pods
kubectl get pods -n default -l app=middleware -w

### 查看Services
kubectl get svc -n default

### 查看Ingress
kubectl get ingress -n default

### 查看PVC
kubectl get pvc -n default

## 📝 查看日志

### MySQL日志
kubectl logs deployment/mysql -n default -f

### Nacos日志
kubectl logs deployment/nacos -n default -f

### Seata日志
kubectl logs deployment/seata -n default -f

### RabbitMQ日志
kubectl logs deployment/rabbitmq -n default -f

### Redis日志
kubectl logs deployment/redis -n default -f

## 🔧 执行命令

### MySQL命令行
kubectl exec -it deployment/mysql -n default -- mysql -u root -p'root123456'

### Redis命令行
kubectl exec -it deployment/redis -n default -- redis-cli

### RabbitMQ管理命令
kubectl exec -it deployment/rabbitmq -n default -- rabbitmq-diagnostics -q ping
kubectl exec -it deployment/rabbitmq -n default -- rabbitmqctl list_users

### Nacos进入Pod
kubectl exec -it deployment/nacos -n default -- bash

### Seata进入Pod
kubectl exec -it deployment/seata -n default -- bash

## 🔍 调试命令

### 查看Pod描述
kubectl describe pod <pod-name> -n default

### 查看PVC详情
kubectl describe pvc <pvc-name> -n default

### 测试服务连接
kubectl run -it --rm debug --image=busybox:latest --restart=Never -- sh
# 在Pod内执行:
nslookup mysql
nslookup nacos
nslookup seata
nslookup rabbitmq
nslookup redis

### 查看Helm值
helm get values middleware -n default

### 查看Helm清单
helm get manifest middleware -n default

## 🗂️ 存储相关

### 查看NFS存储使用情况
kubectl exec -it deployment/mysql -n default -- df -h /var/lib/mysql

### 备份MySQL数据
kubectl exec deployment/mysql -n default -- mysqldump -u root -p'root123456' --all-databases > backup.sql

### 备份Redis数据
kubectl exec deployment/redis -n default -- redis-cli BGSAVE

## 🔐 用户和密码

### MySQL
用户: root, nacos, seata
查看密码: kubectl get secret mysql-secret -n default -o yaml

### RabbitMQ
用户: guest
密码: guest
管理界面: http://rabbitmq:15672

### Nacos
默认用户: nacos
默认密码: nacos (根据生成的密码哈希)

## 📊 性能监控

### 查看Pod资源使用
kubectl top pods -n default

### 查看Node资源使用
kubectl top nodes

### 实时监控Pod
kubectl get pods -n default -w

### 查看事件
kubectl get events -n default --sort-by='.lastTimestamp'

## 🔄 扩容/缩容

### 扩展Nacos副本
kubectl scale deployment nacos --replicas=3 -n default

### 缩减Seata副本
kubectl scale deployment seata --replicas=1 -n default

### 使用Helm修改副本数
helm upgrade middleware ./middleware-helm -n default --set nacos.replicaCount=3

## 🧹 清理

### 删除所有Pod并重启
kubectl rollout restart deployment/mysql -n default
kubectl rollout restart deployment/nacos -n default
kubectl rollout restart deployment/seata -n default
kubectl rollout restart deployment/rabbitmq -n default
kubectl rollout restart deployment/redis -n default

### 删除Pod（会自动重启）
kubectl delete pod <pod-name> -n default

### 清理所有相关资源
helm uninstall middleware -n default
kubectl delete pvc --all -n default

## 🌐 访问服务

### 端口转发 - MySQL
kubectl port-forward service/mysql 3306:3306 -n default
# 然后连接: mysql -u root -p'root123456' -h 127.0.0.1

### 端口转发 - Nacos
kubectl port-forward service/nacos 8848:8848 -n default
# 然后访问: http://localhost:8848/nacos

### 端口转发 - RabbitMQ管理
kubectl port-forward service/rabbitmq 15672:15672 -n default
# 然后访问: http://localhost:15672

### 端口转发 - Redis
kubectl port-forward service/redis 6379:6379 -n default
# 然后连接: redis-cli -h 127.0.0.1

## 📚 Helm命令

### 列出所有版本
helm history middleware -n default

### 回滚到上一个版本
helm rollback middleware -n default

### 回滚到特定版本
helm rollback middleware 1 -n default

### 验证chart
helm lint ./middleware-helm

### 生成模板预览
helm template middleware ./middleware-helm

### dry-run测试
helm install middleware ./middleware-helm -n default --dry-run --debug

## 🆘 故障排查

### 查看最近事件
kubectl get events -n default --sort-by='.lastTimestamp' | tail -20

### 检查Pod初始化日志
kubectl logs <pod-name> -n default --previous

### 查看集群日志
kubectl logs -n kube-system deployment/coredns

### 检查集群状态
kubectl cluster-info
kubectl get nodes -o wide
