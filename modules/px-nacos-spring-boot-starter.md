# px-nacos-spring-boot-starter 开发者指南

> **模块职责**：封装 Nacos 服务注册与发现、配置中心集成，提供统一的 Nacos 连接配置格式（`px.nacos.*`），并自动将其映射到 Spring Cloud Nacos 标准配置。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-nacos-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、`bootstrap.yml` 配置模板

每个业务服务的 `bootstrap.yml` 按以下模板配置，通过 `${px.nacos.*}` 占位符统一引用：

```yaml
spring:
  application:
    name: xxx-service         # 服务名（Nacos 注册名、Redis Key 前缀）
  profiles:
    active: dev               # 环境标识

px:
  nacos:
    ip: 192.168.1.100        # Nacos 服务地址
    port: 8848               # Nacos 端口（默认 8848）
    namespace: dev           # 命名空间（dev/test/prod 对应不同环境）
    username: nacos          # Nacos 用户名
    password: nacos          # Nacos 密码
    group: DEFAULT_GROUP     # 配置分组
    cluster: DEFAULT         # 集群名称

# 以下配置引用 px.nacos.* 中的值，保持统一
spring:
  cloud:
    nacos:
      discovery:
        server-addr: ${px.nacos.ip}:${px.nacos.port}
        namespace: ${px.nacos.namespace}
        username: ${px.nacos.username}
        password: ${px.nacos.password}
        cluster-name: ${px.nacos.cluster}
      config:
        server-addr: ${px.nacos.ip}:${px.nacos.port}
        namespace: ${px.nacos.namespace}
        username: ${px.nacos.username}
        password: ${px.nacos.password}
        group: ${px.nacos.group}
        file-extension: yml   # 配置文件格式
        shared-configs:       # 共享配置（所有服务通用）
          - dataId: nacos-common.yml
            group: ${px.nacos.group}
            refresh: true
```

---

## 三、Nacos 配置文件组织规范

| 配置文件 | 作用 | 说明 |
|----------|------|------|
| `nacos-common.yml` | 所有服务共享配置 | 数据源、Redis、Swagger 公共配置 |
| `{appName}.yml` | 服务专属配置 | 该服务独有的配置项（如特定的业务开关） |
| `{appName}-{profile}.yml` | 环境专属配置 | 覆盖特定环境的配置项 |

### nacos-common.yml 示例结构

```yaml
# 所有服务共享的配置（放在 Nacos nacos-common.yml 中）
spring:
  redis:
    host: redis-server
    port: 6379
    password: ""
    database: 0

px:
  security:
    must-login: true
    door-token: ${DOOR_TOKEN:changeme}

management:
  endpoints:
    web:
      exposure:
        include: health,info
```

---

## 四、配置属性说明

| 属性 | 默认值 | 说明 |
|------|--------|------|
| `px.nacos.ip` | 无 | Nacos 服务 IP 地址 |
| `px.nacos.port` | 无 | Nacos 服务端口（通常 8848） |
| `px.nacos.namespace` | 无 | 命名空间 ID（隔离不同环境） |
| `px.nacos.username` | 无 | 登录用户名 |
| `px.nacos.password` | 无 | 登录密码 |
| `px.nacos.group` | 无 | 配置分组（通常 `DEFAULT_GROUP`） |
| `px.nacos.cluster` | 无 | 集群名称（通常 `DEFAULT`） |

---

## 五、注意事项

- **`bootstrap.yml` 中不要放业务配置**：`bootstrap.yml` 仅用于启动时加载 Nacos，业务配置（数据源、Redis 等）放到 Nacos 的 `nacos-common.yml` 或服务专属配置中
- **命名空间隔离环境**：dev/test/prod 使用不同的 Nacos 命名空间，防止配置污染；注意 `namespace` 填写的是命名空间 ID（UUID 格式），不是名称
- **`spring.application.name` 的重要性**：此配置决定服务在 Nacos 中的注册名、Nacos 自动加载的配置文件名（`{appName}.yml`），以及 Redis Key 前缀，**必须唯一且不能随意修改**
- **动态刷新配置**：在 Bean 上加 `@RefreshScope` 可实现 Nacos 配置变更后自动刷新，无需重启服务
