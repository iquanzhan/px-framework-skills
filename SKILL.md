---
name: px-framework
description: "开发 px-framework 1.1.0-spring-boot3 Java 微服务时使用：编写 Controller、Service、Mapper、Entity、Feign 契约或 starter，调整 Maven/Nacos/数据库配置，以及接入 px-* 组件前，先按任务场景加载对应规范与组件参考。"
---

# px-framework 开发规范

> **适用基线**：px-framework `1.1.0-spring-boot3`，JDK 17 及以上（默认保持 Java 17 release），Spring Boot 3.4.4，Jakarta API，OpenAPI 3。
> **使用方式**：本文只负责路由。开发规范加载 `specs/`，组件 API 与配置加载 `modules/`；不要凭记忆生成框架调用。

## 执行流程

1. 确认目标项目使用 `1.1.0-spring-boot3`，识别本次变更涉及的全部层、配置和组件。
2. 加载下表命中的每份 `specs/*.md`；涉及组件时再加载对应 `modules/*.md`。
3. 类名、方法签名、配置前缀或默认值不确定时，以目标项目实际依赖与当前框架源码核对。
4. 实施后执行已加载分卷末尾的检查清单；每个受影响文件都有核对结论才算完成。

## 开发规范路由

| 任务场景 | 必须加载 | 核心边界 |
| --- | --- | --- |
| 新建/调整 Maven 模块、POM、启动类、API 模块、公共 starter | [`specs/project-structure.md`](specs/project-structure.md) | Java 17 release；BOM 管版本；API 与 starter 职责隔离；Boot 3 自动装配 |
| 命名、对象分层、异常、事务、状态机、转换、配置属性、代码可读性 | [`specs/naming-and-code.md`](specs/naming-and-code.md) | Form/DTO/VO/Entity 分工；业务状态与数据流由 Service 收敛 |
| Controller、ControllerApi、REST、鉴权、校验、Feign 契约与 Fallback | [`specs/web-layer.md`](specs/web-layer.md) | OpenAPI 3；接口不暴露 Entity；Fallback 不伪造成功 |
| Entity、Mapper、Service 查询、MyBatis-Plus、DDL、错误码、SQL 脚本 | [`specs/data-layer.md`](specs/data-layer.md) | Wrapper 不跨 Service；分页稳定排序；MySQL/DM/SQLite 语义同步 |
| `bootstrap.yml`、Nacos、数据源、Redis、Seata、Actuator、生产安全 | [`specs/infrastructure.md`](specs/infrastructure.md) | 业务配置入 Nacos；敏感值无默认值；生产收敛管理端点 |
| Javadoc、测试、提交与交付前检查 | [`specs/team-collaboration.md`](specs/team-collaboration.md) | JUnit Jupiter；检查 Boot 3、分层、事务、SQL 同步和新增错误 |

一个需求可同时命中多份分卷。例如新增带分页与权限的 CRUD，需要加载项目结构、命名、接口层、数据层；若还接入 Redis，则继续加载 Redis 组件文档。

## 组件使用路由

| 需求场景 | artifactId | 加载文档 |
| --- | --- | --- |
| 统一响应、异常、实体基类、登录上下文、校验、枚举、工具类 | `px-common-core` | [`modules/px-common-core.md`](modules/px-common-core.md) |
| 数据源、MyBatis-Plus、分页、自动填充、逻辑删除 | `px-database-spring-boot-starter` | [`modules/px-database-spring-boot-starter.md`](modules/px-database-spring-boot-starter.md) |
| 测试环境空库初始化 | `px-database-auto-fill-spring-boot-starter` | [`modules/px-database-auto-fill-spring-boot-starter.md`](modules/px-database-auto-fill-spring-boot-starter.md) |
| 登录、权限、内部调用鉴权 | `px-security-spring-boot-starter` | [`modules/px-security-spring-boot-starter.md`](modules/px-security-spring-boot-starter.md) |
| 操作日志与数据变更审计 | `px-log-spring-boot-starter` | [`modules/px-log-spring-boot-starter.md`](modules/px-log-spring-boot-starter.md) |
| JSON 序列化与小数格式 | `px-fastjson-spring-boot-starter` | [`modules/px-fastjson-spring-boot-starter.md`](modules/px-fastjson-spring-boot-starter.md) |
| OpenAPI 3 / Knife4j 接口文档 | `px-swagger-spring-boot-starter` | [`modules/px-swagger-spring-boot-starter.md`](modules/px-swagger-spring-boot-starter.md) |
| Redis 缓存与分布式锁 | `px-redis-spring-boot-starter` | [`modules/px-redis-spring-boot-starter.md`](modules/px-redis-spring-boot-starter.md) |
| OpenFeign 调用与认证上下文透传 | `px-openfeign-spring-boot-starter` | [`modules/px-openfeign-spring-boot-starter.md`](modules/px-openfeign-spring-boot-starter.md) |
| 部门/用户数据权限 | `px-data-permission-spring-boot-starter` | [`modules/px-data-permission-spring-boot-starter.md`](modules/px-data-permission-spring-boot-starter.md) |
| 跨服务分布式事务 | `px-seata-spring-boot-starter` | [`modules/px-seata-spring-boot-starter.md`](modules/px-seata-spring-boot-starter.md) |
| WebSocket 会话、监听与推送 | `px-websocket-spring-boot-starter` | [`modules/px-websocket-spring-boot-starter.md`](modules/px-websocket-spring-boot-starter.md) |
| Quartz 定时任务 | `px-job-spring-boot-starter` | [`modules/px-job-spring-boot-starter.md`](modules/px-job-spring-boot-starter.md) |
| Word/PDF 报表 | `px-report-spring-boot-starter` | [`modules/px-report-spring-boot-starter.md`](modules/px-report-spring-boot-starter.md) |
| Nacos 注册与配置装载 | `px-nacos-spring-boot-starter` | [`modules/px-nacos-spring-boot-starter.md`](modules/px-nacos-spring-boot-starter.md) |
| 启动完成信息 | `px-banner-spring-boot-starter` | [`modules/px-banner-spring-boot-starter.md`](modules/px-banner-spring-boot-starter.md) |
| 文件上传、覆盖、查询与下载 | `px-api-file` | [`modules/px-api-file.md`](modules/px-api-file.md) |

## 关键门禁

- 子模块依赖由 `px-dependencies` 管理，不为受管组件写版本号。
- Validation 与 Servlet 使用 `jakarta.*`；接口文档使用 `io.swagger.v3.oas.annotations.*`。
- 当前认证 Header 是 `Authentication`，不是标准 Bearer 协议；不得擅自改写。
- `@OperateLog` 标在 Controller 操作入口；`@AuditLog` 标在 Service 实现类的 public 变更方法。
- Redis Key 不手工添加框架前缀；锁优先使用 `executeWithLock`。
- 单服务事务使用 `@Transactional`，跨服务原子操作才使用 `@GlobalTransactional`，同一方法不混用。
- 数据结构或初始化数据变化时，同步维护 MySQL、DM、SQLite 三种方言脚本。
- 数据库自动初始化组件只用于测试环境空库，不承担生产数据库版本管理。