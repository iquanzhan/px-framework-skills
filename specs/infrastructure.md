# 配置与基础设施规范

> **所属**：px-framework 开发规范分卷（对应原 `SKILL.md` 第五章）
> **加载时机**：编写 bootstrap.yml / Nacos 配置中心 / 多环境切换 / 生产安全开关
> **相关分卷**：[项目结构](./project-structure.md) · [命名与代码](./naming-and-code.md) · [接口层](./web-layer.md) · [数据层](./data-layer.md) · [团队协作](./team-collaboration.md)
> **组件详情**：[`../modules/px-nacos-spring-boot-starter.md`](../modules/px-nacos-spring-boot-starter.md) · [`../modules/px-database-spring-boot-starter.md`](../modules/px-database-spring-boot-starter.md) · [`../modules/px-swagger-spring-boot-starter.md`](../modules/px-swagger-spring-boot-starter.md)

---

## 5.1 强制规则

- `bootstrap.yml` 只放 Nacos 连接配置，**业务配置（数据源/Redis/安全等）全部放 Nacos**
- Nacos 命名空间填写 **ID（UUID 格式）**，不是命名空间名称字符串
- **生产环境关闭 Swagger**：`px.swagger.enabled: false`
- 敏感配置通过环境变量注入：`${ENV_VAR:defaultValue}`

## 5.2 bootstrap.yml 多环境拆分

推荐三文件分离模式：

**`bootstrap.yml`**（公共，提交 git）：

```yaml
spring:
  application:
    name: {service-name}                    # 全局唯一
  profiles:
    active: dev                             # 部署时覆盖：--spring.profiles.active=test

px:
  nacos:
    ip: ${NACOS_HOST:192.168.x.x}
    port: 8848
    namespace: ${NACOS_NAMESPACE:dev}       # 命名空间 ID（非名称）
    username: ${NACOS_USERNAME:nacos}
    password: ${NACOS_PASSWORD:nacos}
    group: DEFAULT_GROUP
    cluster: DEFAULT
  swagger:
    base-package: com.zdpx.project.{module}.controller
    title: {模块} API 文档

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
        file-extension: yml
        shared-configs:
          - dataId: nacos-common.yml
            group: ${px.nacos.group}
            refresh: true
```

**`bootstrap-dev.yml`**（开发，提交 git，填写开发 Nacos 地址）：

```yaml
px:
  nacos:
    ip: 192.168.x.x
    port: 8848
    namespace: {dev-namespace-uuid}         # 命名空间 UUID
```

**`bootstrap-test.yml`**（测试/生产，不含敏感值，通过环境变量注入）：

```yaml
px:
  nacos:
    ip: ${NACOS_IP}
    port: ${NACOS_PORT:8848}
    namespace: ${NACOS_NAMESPACE}
```

## 5.3 Nacos 配置文件组织规则

```text
Nacos 配置中心（同一命名空间内）
├── nacos-common.yml          所有服务共享（Redis、安全公共配置、Swagger 公共）
├── {appName}.yml             服务专属（数据源、端口、业务开关）
└── {appName}-{profile}.yml   环境专属（可选，覆盖前两个）
```

## 5.4 `{appName}.yml` 典型内容

```yaml
server:
  port: 8xxx

px:
  database:
    data-source-config:
      url: jdbc:dm://127.0.0.1:5236/{DB_SCHEMA}
      username: ${DB_USERNAME:root}
      password: ${DB_PASSWORD:123456}
      driver-class-name: dm.jdbc.driver.DmDriver
    druid:
      user-name: admin                  # Druid 监控界面登录用户
      password: admin                   # Druid 监控界面登录密码
    global-config:
      enable-logic-delete: true         # 逻辑删除（默认字段 delete_status）
      enable-create-time: true          # 创建时间自动填充
      enable-update-time: true          # 更新时间自动填充
      enable-version: true              # 乐观锁版本号（字段 version）
  swagger:
    base-package: com.zdpx.project.{module}.controller
    title: {模块} API 文档
    enabled: true                       # 生产环境改为 false
    enabled-auth: true                  # 生产建议保持 true
  logging:
    operator-log:
      enabled: true                     # false = 关闭操作日志记录
    http-log:
      enabled: true                     # false = 关闭 API 请求日志输出
  open-feign:
    # 开发环境指定被调服务 IP，测试/生产置空走 Nacos 服务发现
    system-url: ""
    xxx-url: ""
```

> - Druid 监控界面：`http://ip:port/druid/`
> - Swagger 文档：`http://ip:port/doc.html`

## 5.5 基础设施检查清单

- [ ] `spring.application.name` 全局唯一
- [ ] `bootstrap.yml` 中无数据源/Redis 等业务配置
- [ ] Nacos namespace 填写的是 ID 而非名称字符串
- [ ] 生产环境 `px.swagger.enabled: false`
- [ ] 敏感配置通过环境变量注入（`${ENV_VAR:default}`）
