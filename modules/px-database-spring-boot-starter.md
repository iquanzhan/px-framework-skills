# px-database-spring-boot-starter 开发者指南

> **模块职责**：集成 Druid 连接池与 MyBatis Plus，提供数据源配置、实体自动填充、分页插件、逻辑删除及查询基础设施。所有需要操作数据库的模块必须引入。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-database-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、Nacos 中的数据源配置（必须）

数据源配置统一放在 Nacos 的 `nacos-common.yml` 或业务服务自己的 `{appName}.yml` 中。

### 2.1 数据源连接

框架默认适配**达梦数据库（DM）**：

```yaml
px:
  database:
    data-source-config:
      driver-class-name: dm.jdbc.driver.DmDriver
      url: jdbc:dm://127.0.0.1:5236/{DB_SCHEMA}
      username: ${DB_USERNAME:user}
      password: ${DB_PASSWORD:password}
```

> 如需接入 MySQL，driver/url 改为 `com.mysql.cj.jdbc.Driver` + `jdbc:mysql://...`；框架的 SQL 构造与 MyBatis Plus 行为通用，但字段命名仍建议保持 DM 规范（全大写）。

### 2.2 Druid 监控

```yaml
px:
  database:
    druid:
      user-name: admin            # Druid 监控界面登录用户（默认 admin）
      password: admin             # Druid 监控界面登录密码（默认 admin）
```

**访问地址**：`http://{host}:{port}/druid/` → 输入上述账密登录，可查看慢 SQL、SQL 监控、URL 统计、数据源配置、SQL 防火墙等。**生产环境务必修改默认密码或通过网络层限制外部访问**。

### 2.3 全局配置（逻辑删除 / 自动填充 / 乐观锁）

```yaml
px:
  database:
    global-config:
      # 逻辑删除
      enable-logic-delete: true          # 逻辑删除开关（默认 true）
      logic-delete-field: deleteStatus   # 逻辑删除字段名（默认 deleteStatus）
      logic-delete-value: "1"            # 已删除值（默认 "1"）
      logic-not-delete-value: "0"        # 未删除值（默认 "0"）
      # 自动填充
      enable-create-time: true           # 自动填充 createTime（默认 true）
      create-time-field: createTime      # 创建时间字段名（默认 createTime）
      enable-update-time: true           # 自动填充 updateTime（默认 true）
      update-time-field: updateTime      # 更新时间字段名（默认 updateTime）
      enable-creator: true               # 自动填充 creator（默认 true）
      creator-field: creator             # 创建人字段名（默认 creator）
      enable-editor: true                # 自动填充 editor（默认 true）
      editor-field: editor               # 更新人字段名（默认 editor）
      # 乐观锁
      enable-version: true               # 乐观锁版本号（默认 true）
      version-field: version             # 版本号字段名（默认 version）
      # DM 数据库适配
      capital-mode: true                 # 大写模式（默认 true，适配 DM 默认大写）
      column-format: "%s"                # 列名格式化（默认 %s 不转换）
```

> 大多数情况下无需修改 `global-config`，直接使用默认值即可。使用乐观锁时，Entity 字段加 `@Version` + `version` 字段即可自动管理版本号。

---

## 三、Mapper 规范

```java
import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface XxxMapper extends BaseMapper<XxxEntity> {
    // 简单 CRUD 直接使用 BaseMapper 内置方法
    // 复杂查询在 resources/mapping/XxxMapper.xml 中编写
}
```

XML 文件路径约定（`src/main/resources/mapping/XxxMapper.xml`）：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE mapper PUBLIC "-//mybatis.org//DTD Mapper 3.0//EN"
        "http://mybatis.org/dtd/mybatis-3-mapper.dtd">
<mapper namespace="com.zdpx.xxx.mapper.XxxMapper">
    <!-- 自定义 SQL -->
</mapper>
```

---

## 四、BaseSearch 与 BaseSearchHandler

### BaseSearch（查询参数基类）

所有查询参数对象继承 `BaseSearch`，自动获得时间范围和排序能力：

```java
import com.zdpx.pxframework.database.entity.BaseSearch;

@Data
@EqualsAndHashCode(callSuper = false)
@Schema(name = "xxx查询条件")
public class XxxQuery extends BaseSearch {
    @Schema(description = "名称")
    private String name;
}
```

| 字段 | 说明 | 前端传参示例 |
|------|------|------------|
| `startDate` | 创建时间起始 | `2025-01-01` |
| `endDate` | 创建时间结束 | `2025-12-31` |
| `sortBy` | 排序字段（驼峰，自动转下划线） | `createTime` |
| `sort` | 排序方向 | `asc` / `desc` |

### BaseSearchHandler（填充查询条件）

```java
import com.zdpx.pxframework.database.handler.BaseSearchHandler;

// Service 中标准查询写法
private QueryWrapper<XxxEntity> buildWrapper(XxxQuery query) {
    QueryWrapper<XxxEntity> wrapper = new QueryWrapper<>();
    // 1. 填充时间范围和排序（来自 BaseSearch）
    BaseSearchHandler.fillSearchWrapper(query, wrapper);
    // 2. 追加业务条件
    wrapper.lambda()
        .like(StringUtils.isNotBlank(query.getName()), XxxEntity::getName, query.getName());
    return wrapper;
}
```

---

## 五、分页查询标准写法

```java
// Controller 层
@GetMapping("/{size}/{page}")
public Result<PageResult<XxxEntity>> search(
        @PathVariable Long size,
        @PathVariable Long page,
        XxxQuery query) {
    if (page <= 0) page = 1L;
    if (size <= 0) size = 10L;

    Page<XxxEntity> pageParam = new Page<>(page, size);
    xxxService.page(pageParam, buildWrapper(query));

    return Result.success(new PageResult<>(
        pageParam.getTotal(),
        pageParam.getSize(),
        pageParam.getCurrent(),
        pageParam.getRecords()
    ));
}
```

---

## 六、自动填充机制

`PxMetaObjectHandler` 在引入本模块后**自动装配**，无需任何配置，按以下规则填充：

| 字段 | INSERT 时 | UPDATE 时 |
|------|-----------|-----------|
| `creator` | 当前登录用户 ID | - |
| `createTime` | 当前时间 | - |
| `editor` | 当前登录用户 ID | 当前登录用户 ID |
| `updateTime` | 当前时间 | 当前时间 |
| `deleteStatus` | `0`（未删除） | - |

> 如果当前请求未携带登录信息（如内部调用），`creator`/`editor` 填充为空字符串，不会报错。

---

## 七、逻辑删除

引入本模块后逻辑删除默认开启，Java 侧字段类型为 **`Integer`**（`0`=正常，`1`=已删除）：

```java
// BaseEntity 已定义，业务 Entity 继承即可
@TableLogic
@TableField(fill = FieldFill.INSERT)
private Integer deleteStatus;
```

**触发逻辑删除的方法**：调用 MyBatis Plus 的 `removeById` / `remove` 方法时，实际执行 `UPDATE ... SET delete_status = 1`，查询时自动追加 `delete_status = 0` 条件。

```java
// 逻辑删除（底层执行 UPDATE，不是 DELETE）
xxxMapper.deleteById(id);
xxxService.removeById(id);
xxxService.remove(new LambdaQueryWrapper<Xxx>().eq(Xxx::getStatus, 0));

// 如需物理查询已删除数据，使用 @TableField(select = false) 或自定义 SQL 绕过
```

---

## 八、注意事项

- **Mapper 必须加 `@Mapper` 注解**，或在启动类上加 `@MapperScan("com.zdpx.xxx.mapper")`
- **`deleteStatus` 字段必须存在**：每张业务表都需有 `delete_status` 字段（`TINYINT DEFAULT 0`），否则逻辑删除报错
- **禁止修改 `creator`/`createTime`**：这两个字段 `fill = FieldFill.INSERT`，UPDATE 时不会覆盖，但业务代码中不应手动赋值
- **排序字段传参用驼峰**：`BaseSearchHandler` 会自动将 `createTime` → `create_time` 转换为 SQL 下划线格式
