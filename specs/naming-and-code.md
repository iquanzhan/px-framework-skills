# 命名与代码规范

> **所属**：px-framework 开发规范分卷（对应原 `SKILL.md` 第二章）
> **加载时机**：Controller/Service/Entity 命名、对象转换、异常/事务/配置读取、枚举、选框架工具类
> **相关分卷**：[项目结构](./project-structure.md) · [接口层](./web-layer.md) · [数据层](./data-layer.md) · [配置基础设施](./infrastructure.md) · [团队协作](./team-collaboration.md)
> **组件详情**：框架工具类详见 [`../modules/px-common-core.md`](../modules/px-common-core.md)

---

## 2.1 方法命名规范

| 层 | 操作 | 方法名 |
| --- | --- | --- |
| Controller | 分页查询 | `search` / `searchPage` |
| Controller | 列表查询 | `list` |
| Controller | 单条查询 | `detail` |
| Controller | 新增 | `add` |
| Controller | 修改 | `updateById` |
| Controller | 删除 | `deleteById` / `batchDelete` |
| Service | 分页查询 | `page` |
| Service | 列表查询 | `listByXxx` / `list` |
| Service | 单条查询 | `getOne` / `getByXxx` |
| Service | 新增 | `add` |
| Service | 修改 | `saveXxx` / `updateXxx` |
| Service | 删除 | `deleteById` / `removeById` |

## 2.2 对象命名规范

| 类型 | 定义 | 示例 |
| --- | --- | --- |
| `entity` | 数据库持久化模型，仅在数据层与 Service 内部流转 | `XxxEntity` |
| `bo` | 业务对象，跨层传递复合业务数据 | `XxxBO` |
| `query` | 查询入参，参数 ≥ 3 个时使用 | `XxxQuery` |
| `form` | 新增、修改等写操作的接口入参 | `XxxForm` |
| `vo` | Controller / Feign 对外返回的稳定视图 | `XxxVo` |

**分层边界：**

- Controller 接收 `Form` / `Query`，返回 `Vo` / `PageResult<Vo>`；公开 HTTP 与 Feign 契约不直接暴露 Entity
- Service 负责 Form→Entity、Entity→Vo 转换以及分页、查询条件构建
- Entity 只表达持久化结构，不承载接口参数校验和对外响应契约

## 2.3 返回值规范

- **Controller 有数据**：`Result<XxxVo>` 或 `Result<PageResult<XxxVo>>`
- **Controller 无数据**：`Result<Boolean>` + `return Result.success(true);`
- **Service 不返回 Web 层 `Result`**；纯命令可返回 `void`，需要反馈结果时返回 ID、Vo 或明确的业务结果类型，错误统一 `throw new GlobalException(...)`

## 2.4 异常处理规范

- 统一使用 `throw new GlobalException(XxxCodeMsg.XXX)` 抛出业务异常
- **不捕获 `GlobalException`**，由框架 `GlobalExceptionHandler` 统一处理
- **尽量少用 try-catch**：业务错误直接抛 `GlobalException`，仅在需要对第三方库异常进行转换包装时才使用
- 参数校验失败由 `GlobalExceptionHandler` 统一拦截，无需在接口内单独处理

## 2.5 事务规范

| 场景 | 注解 |
| --- | --- |
| 单服务多表操作 | `@Transactional(rollbackFor = Exception.class)` |
| 跨微服务原子操作 | `@GlobalTransactional(rollbackFor = Exception.class)` |
| 只读查询 | 不加事务 |

- **禁止在 Controller 上加 `@Transactional`**
- `@Transactional` 与 `@GlobalTransactional` 不可混用在同一方法上

## 2.6 数据查询规范

- `QueryWrapper` 可作为 `BaseSearchHandler` 填充通用时间和排序条件的载体；业务字段条件使用 `wrapper.lambda()` 或直接使用 `LambdaQueryWrapper`
- 业务条件使用方法引用表达列名，如 `XxxEntity::getName`，字符串列名仅限无法由 Lambda 表达且经过审查的底层 SQL 场景
- **跨 Service 调用时不传递 `Wrapper`**；调用方调用被调用 Service 自己封装的查询方法

```java
// ❌ 错误：跨 Service 传递 Wrapper
List<Dept> list = deptService.list(new LambdaQueryWrapper<Dept>().eq(Dept::getName, name));

// ✅ 正确：被调用 Service 封装查询方法
List<Dept> list = deptService.listByNameAndParentId(name, parentId);
```

## 2.7 对象转换规范（MapStruct）

减少使用 `BeanUtil.copyProperties()`（无类型安全保障），推荐用 MapStruct：

```java
@Mapper(componentModel = "spring")
public interface XxxConverter {
    XxxEntity form2Entity(XxxForm form);
    XxxVo entity2Vo(XxxEntity entity);
    List<XxxVo> entityList2VoList(List<XxxEntity> list);

    // 更新已有实体，避免覆盖 ID、审计字段等持久化属性
    void updateEntity(XxxForm form, @MappingTarget XxxEntity entity);

    // 字段名不一致时用 @Mapping 映射
    @Mapping(source = "srcField", target = "dstField")
    XxxVo entityWithMap(XxxEntity entity);
}

// 使用：像普通 Bean 一样注入
@Resource private XxxConverter xxxConverter;
XxxVo vo = xxxConverter.entity2Vo(entity);
```

## 2.8 配置读取规范

**禁止**在业务类中直接用 `@Value` 读取配置，**必须声明 `@ConfigurationProperties` 属性类**并设置合理默认值：

```java
@Data
@ConfigurationProperties(prefix = "px.xxx")
public class XxxProperties {
    private String host = "localhost";
    private Integer port = 8080;
}
```

## 2.9 枚举规范

**所有业务枚举必须实现 `BaseEnum<V>` 或 `BaseIntegerEnum`**（框架标准契约），不要各自造轮子定义 `getValue/getName`：

```java
import com.zdpx.pxframework.core.enums.BaseIntegerEnum;
import com.baomidou.mybatisplus.annotation.EnumValue;

public enum StatusEnum implements BaseIntegerEnum {

    NORMAL(0, "正常"),
    DISABLED(1, "禁用");

    @EnumValue                  // MyBatis Plus 持久化此字段
    private final Integer value;
    private final String name;

    StatusEnum(Integer value, String name) {
        this.value = value;
        this.name = name;
    }

    @Override public Integer getValue() { return value; }
    @Override public String  getName()  { return name; }
}
```

- 查找使用 `EnumUtil.ofValue(StatusEnum.class, 1)` 或 `EnumUtil.ofValueOrThrow(...)`
- 数据库字段类型用 `TINYINT` 或 `INT`，MyBatis Plus 自动与 `@EnumValue` 字段对应
- **禁止**在枚举内再写 `ofCode` / `fromInt` 这类查找方法，统一用 `EnumUtil`

## 2.10 框架工具类选型

下表为业务编码时**首选**的框架工具类，避免引入第三方等价库或重复造轮子。详细 API 见 [`../modules/px-common-core.md`](../modules/px-common-core.md)。

| 场景 | 优先使用 | 替代等价（禁用） |
| --- | --- | --- |
| Bean/List 拷贝 | `PxBeanUtil.copyProperties` / `copyListProperties` | Spring `BeanUtils`、Apache `BeanUtils`（无类型安全） |
| 获取客户端 IP | `IpUtil.getIpAddr(request)` | 手写读取 `X-Forwarded-For` |
| 脱离上下文拿 Request/Response | `RequestUtil.getRequest()` / `getResponse()` | 手写 `RequestContextHolder` |
| File/Stream ↔ MultipartFile | `MultipartUtil.file2MultipartFile` / `inputStream2MultipartFile` | 自行 new `MockMultipartFile` |
| 脱离 DI 获取 Bean | `SpringContextHolderUtil.getBean(Xxx.class)` | 自行实现 `ApplicationContextAware` |
| 本地 JSON 文件导出 | `ExportFileUtil.createJsonFile` | 手写 `File` + `FileWriter`（临时目录硬编码 `./temp/`） |

> **对象转换优先级**：`MapStruct`（跨层转换） > `PxBeanUtil.copyProperties`（同结构快速拷贝） > 手写 getter/setter。

## 2.11 状态机与方法组织

- 更新、审核、启停、撤销等状态操作先声明“当前状态 → 目标状态”的允许集合，再执行写入；状态判断不要散落在 Controller、转换器或多个私有方法中。
- Controller 只做接入编排，Service 承担业务状态转换、事务边界和跨资源协调；Mapper 不承载业务决策。
- 类内方法按调用链组织：公开入口在前，与入口强相关的私有方法紧邻其后；不要为了字母顺序打断阅读流。
- 方法体按“参数校验 → 前置查询 → 规则判断 → 对象转换 → 状态设置 → 保存 → 后置处理 → 返回”渐进组织，大块业务步骤之间留空行。
- 出现参数爆发时，先收敛为 Form、DTO 或命令对象；出现数据流回溯或 Controller 聚集复杂逻辑时，先调整职责和状态流向，不继续增加条件分支。

## 2.12 注释与可读性边界

- 注释解释业务意图、约束、风险、状态转换和补偿原因，不复述代码表面行为。
- 对外模型、核心业务对象和配置属性类型说明职责边界；公共方法说明输入、输出与失败语义。
- 权限判断、跨服务调用、缓存一致性、事务关键写入和异常补偿存在非显然约束时补充注释。
- 注释无法解释清楚的复杂度优先通过拆分职责、命名和数据结构解决。
