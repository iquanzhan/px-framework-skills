# px-fastjson-spring-boot-starter 开发者指南

> **模块职责**：将 Spring MVC 的 HTTP 消息转换器替换为 FastJSON2，并配置统一的序列化行为（空值处理、日期格式、字符集等），同时提供 `@DecimalFormat` 注解控制数值精度。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-fastjson-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、默认序列化行为（无需配置，开箱即用）

引入后所有接口响应自动应用以下规则：

| 规则 | 行为 |
|------|------|
| 字符串空值 | `null` → `""` |
| 数字空值 | `null` → `0` |
| 列表空值 | `null` → `[]` |
| Boolean 空值 | `null` → `false` |
| Map 空值 | `null` 的 Value 保留（不忽略） |
| 日期格式 | 统一输出 `yyyy-MM-dd HH:mm:ss` |
| 字符集 | `UTF-8` |

---

## 三、`@DecimalFormat` — 控制小数精度

包路径：`com.zdpx.pxframework.core.annotation.DecimalFormat`

标注在 VO 或实体的数值字段上，控制 JSON 序列化时的小数位数：

```java
import com.zdpx.pxframework.core.annotation.DecimalFormat;

@Data
public class XxxVo {

    // 保留2位小数，末尾补零（如 1.5 → "1.50"）
    @DecimalFormat(value = 2, polishingZero = true)
    private BigDecimal amount;

    // 保留3位小数，不补零（如 1.5 → "1.5"）
    @DecimalFormat(value = 3)
    private Double rate;

    // 不加注解：原样输出，不做精度处理
    private BigDecimal originalValue;
}
```

### `@DecimalFormat` 属性说明

| 属性 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `value` | `int` | `2` | 保留小数位数 |
| `polishingZero` | `boolean` | `true` | 是否在末尾补零（`1.5` → `"1.50"`）。默认 true，若不希望补零需显式设为 false |

> `@DecimalFormat` 仅作用于 **JSON 序列化输出**，不影响数据库存储和计算逻辑。

---

## 四、日期字段序列化

框架统一配置日期格式为 `yyyy-MM-dd HH:mm:ss`，适用于 `LocalDateTime`、`Date` 类型。

若个别字段需要不同格式，使用 FastJSON2 的 `@JSONField` 注解覆盖：

```java
import com.alibaba.fastjson2.annotation.JSONField;

@Data
public class XxxVo {
    // 全局格式（yyyy-MM-dd HH:mm:ss），无需注解
    private LocalDateTime createTime;

    // 仅输出日期部分
    @JSONField(format = "yyyy-MM-dd")
    private LocalDate birthDate;

    // 时间戳格式（毫秒）
    @JSONField(format = "millis")
    private LocalDateTime timestamp;
}
```

---

## 五、注意事项

- **不要同时引入 Jackson 序列化配置**：FastJSON2 替换了默认的 Jackson 转换器，混用会导致序列化行为不一致
- **`null` 字符串序列化为空字符串**：前端接收到的字符串字段不会出现 `null`，但在 Java 代码中仍需注意判断 `null`（数据库查询结果未经序列化）
- **`@DecimalFormat` 只影响输出**：前端传入的数值不受此注解影响，后端计算和存储仍使用原始精度
- **反序列化支持自动类型**：框架配置了 `SupportAutoType` 和 `IgnoreAutoTypeNotMatch`，支持多态 JSON 反序列化，但请勿将不信任的外部 JSON 直接反序列化为 Object 类型
