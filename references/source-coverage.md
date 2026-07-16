# 规范来源覆盖矩阵

本文用于维护 Skill 完整性，不属于普通开发任务的运行时参考。组件事实以 `public-platform-back` 当前源码、POM 和资源配置为准；项目规则用于补充开发约束，框架文档用于补充可被源码验证的使用场景。

## `.cursor/rules` 覆盖

| 规则源 | Skill 落点 | 结论 |
| --- | --- | --- |
| `01-project-overview.mdc` | `SKILL.md`、`specs/project-structure.md` | 采纳 Spring Boot 3/JDK17/模块基线；项目业务版本不进入通用 Skill |
| `02-module-structure.mdc` | `specs/project-structure.md`、`specs/web-layer.md` | 采纳业务、common、API、网关、认证职责边界 |
| `03-development-standards.mdc` | `specs/naming-and-code.md`、`specs/web-layer.md`、`specs/data-layer.md` | 按分层拆分采纳 |
| `04-tech-stack.mdc` | `SKILL.md`、`specs/infrastructure.md` | 采纳当前开发技术栈；具体版本以源码/POM 为准 |
| `05-database-design.mdc` | `specs/data-layer.md` | 采纳通用字段、索引、脚本与数据处理约束 |
| `06-utils-and-constants.mdc` | `specs/naming-and-code.md`、`modules/px-common-core.md` | 以当前核心源码类名校准后采纳 |
| `07-microservice-architecture.mdc` | `specs/project-structure.md`、`specs/web-layer.md`、Seata/OpenFeign 组件文档 | 按服务职责、通信和事务边界合并 |
| `08-startup-guide.mdc` | `specs/infrastructure.md` | 仅采纳当前开发启动原则；历史环境版本不复制 |
| `09-feign-api.mdc` | `specs/web-layer.md`、`modules/px-openfeign-spring-boot-starter.md` | 采纳契约、依赖与 Fallback 边界 |
| `10-mybatis-plus.mdc` | `specs/data-layer.md`、数据库组件文档 | 采纳 Wrapper、稳定分页、复杂查询和更新范围规则 |
| `11-enum-advanced.mdc` | `specs/naming-and-code.md`、`modules/px-common-core.md` | 采纳对象分工、枚举和值转换规则 |
| `12-pom-templates-boot3.mdc` | `specs/project-structure.md` | 采纳 Java 17、BOM、starter 自动装配和 JUnit Jupiter |
| `13-openapi3.mdc` | `specs/web-layer.md`、Swagger 组件文档 | 采纳 OpenAPI 3 文档与模型边界 |
| `14-code-readability.mdc` | `specs/naming-and-code.md` | 采纳调用链排序、方法组织和复杂度收敛 |
| `15-submit-checklist.mdc` | `specs/team-collaboration.md` | 合并为交付质量检查清单 |

## 框架文档主题覆盖

| 文档主题 | Skill 落点 | 处理 |
| --- | --- | --- |
| 项目结构、开发约定、异常、实体、参数校验 | 六份 `specs/*.md` | 以当前规则与源码校准后合并 |
| 日志组件、数据审计 | `modules/px-log-spring-boot-starter.md` | 操作日志与数据审计共置于同一 artifact 文档 |
| JSON、数据库、接口文档、远程调用、安全、数据权限、缓存、Seata | 对应 `modules/*.md` | 采纳当前源码可验证 API 和配置 |
| 分布式锁 | `modules/px-redis-spring-boot-starter.md` | 并入实际提供锁服务的 Redis artifact |
| 文件服务 | `modules/px-api-file.md` | 依据当前 Feign、下载工具与清理任务重写 |
| 定时任务、报表 | Job、Report 组件文档 | 采纳当前源码能力 |
| 数据库自动初始化 | `modules/px-database-auto-fill-spring-boot-starter.md` | 限定 test profile 空库初始化，不描述为生产版本管理 |
| 数据库文档组件 | 无运行时入口 | 当前父模块和 BOM 未发现该 artifact，不列为可用组件 |
| 服务监控 | `specs/infrastructure.md` | 按 Spring Boot Admin Client + Actuator 接入，不列为 px starter |
| 部署、Docker、Jenkins、IDE 插件 | 无 | 超出编码规范与组件使用参考范围 |

## 当前源码模块覆盖

### `px-common` 16 个模块

| 模块 | 覆盖位置 |
| --- | --- |
| `px-common-core` | `modules/px-common-core.md` |
| `px-swagger-spring-boot-starter` | `modules/px-swagger-spring-boot-starter.md` |
| `px-fastjson-spring-boot-starter` | `modules/px-fastjson-spring-boot-starter.md` |
| `px-database-spring-boot-starter` | `modules/px-database-spring-boot-starter.md` |
| `px-security-spring-boot-starter` | `modules/px-security-spring-boot-starter.md` |
| `px-redis-spring-boot-starter` | `modules/px-redis-spring-boot-starter.md` |
| `px-openfeign-spring-boot-starter` | `modules/px-openfeign-spring-boot-starter.md` |
| `px-seata-spring-boot-starter` | `modules/px-seata-spring-boot-starter.md` |
| `px-log-spring-boot-starter` | `modules/px-log-spring-boot-starter.md` |
| `px-nacos-spring-boot-starter` | `modules/px-nacos-spring-boot-starter.md` |
| `px-data-permission-spring-boot-starter` | `modules/px-data-permission-spring-boot-starter.md` |
| `px-report-spring-boot-starter` | `modules/px-report-spring-boot-starter.md` |
| `px-database-auto-fill-spring-boot-starter` | `modules/px-database-auto-fill-spring-boot-starter.md` |
| `px-banner-spring-boot-starter` | `modules/px-banner-spring-boot-starter.md` |
| `px-job-spring-boot-starter` | `modules/px-job-spring-boot-starter.md` |
| `px-websocket-spring-boot-starter` | `modules/px-websocket-spring-boot-starter.md` |

### `px-api` 3 个模块

| 模块 | 覆盖位置 |
| --- | --- |
| `px-api-file` | 独立组件参考 `modules/px-api-file.md` |
| `px-api-system` | OpenFeign、Security、Log、Data Permission、Job 等组件文档中的系统服务契约 |
| `px-api-auth` | OpenFeign 与 Security 组件文档中的认证服务契约 |

## 维护完成条件

- 规则源新增、删除或改变语义时，本矩阵和对应运行时分卷同步更新。
- 新增源码 artifact 时，确认它需要独立组件文档还是归入已有 artifact；所有 `modules/*.md` 必须在 `SKILL.md` 建立入口。
- 类名、方法签名、配置前缀和默认值必须能从当前源码核实。