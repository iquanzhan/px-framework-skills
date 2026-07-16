[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$issues = [System.Collections.Generic.List[string]]::new()

function Add-Issue {
    param(
        [string]$Path,
        [int]$Line,
        [string]$Message
    )

    $relativePath = [System.IO.Path]::GetRelativePath($root, $Path)
    $issues.Add("${relativePath}:${Line}: ${Message}")
}

$markdownFiles = Get-ChildItem -Path $root -Recurse -File -Filter '*.md' |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' }

$forbiddenPatterns = @(
    @{ Pattern = 'javax\.validation'; Message = 'Spring Boot 3 规范必须使用 jakarta.validation' },
    @{ Pattern = 'Result<\w*Entity>'; Message = 'HTTP/Feign 响应不得直接暴露 Entity' },
    @{ Pattern = '@RequestBody[^\r\n]*\w*Entity'; Message = 'HTTP/Feign 入参不得直接使用 Entity' },
    @{ Pattern = 'resources/mapper/'; Message = 'Mapper XML 目录统一为 resources/mapping/' },
    @{ Pattern = 'door-token:\s*(?!\$\{)[^\s#]+'; Message = 'door-token 必须通过无默认值环境变量注入' },
    @{ Pattern = 'password:\s*(admin|nacos|123456|password)\b'; Message = '示例不得包含可工作的弱密码' },
    @{ Pattern = '\$\{(?:[^}:]*PASSWORD|SECURITY_DOOR_TOKEN):[^}]+\}'; Message = '敏感环境变量不得提供默认值' },
    @{ Pattern = '@RequestHeader\s*\(\s*"Authorization"\s*\)'; Message = '当前框架认证 Header 必须使用 Authentication' },
    @{ Pattern = 'Authorization\s*:\s*Bearer'; Message = '当前框架不支持 Authorization Bearer 协议' },
    @{ Pattern = '输入\s*`Bearer\s+\{token\}`'; Message = '当前框架不会移除 Bearer 前缀' },
    @{ Pattern = 'com\.zdpx\.pxframework\.datapermission\.entity\.BasePermissionEntity'; Message = 'BasePermissionEntity 位于 com.zdpx.pxframework.core.entity' },
    @{ Pattern = '(?:^|\r?\n)\s*ImageUtil\.compress\s*\('; Message = '当前 ImageUtil 不提供 compress 方法' },
    @{ Pattern = 'tryLock\s*\([^,\r\n]+,\s*0\s*\)'; Message = 'tryLock 第二个参数是持锁时间，禁止传 0 表达零等待' },
    @{ Pattern = '\|\s*`(?:creator|editor)`\s*\|\s*当前登录用户\s*ID'; Message = 'creator/editor 当前填充 LoginUser.userName，不是用户 ID' },
    @{ Pattern = 'creator`/`editor`[^\r\n]*填充为空字符串'; Message = '无登录用户时源码不会主动填充空字符串' },
    @{ Pattern = 'new\s+WebSocket\s*\([^\r\n]*\?token='; Message = '当前 WebSocket 握手未显式支持 query token' }
)

foreach ($file in $markdownFiles) {
    $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8

    foreach ($rule in $forbiddenPatterns) {
        foreach ($match in [regex]::Matches($content, $rule.Pattern, 'IgnoreCase')) {
            $line = 1 + ([regex]::Matches($content.Substring(0, $match.Index), "`n")).Count
            Add-Issue -Path $file.FullName -Line $line -Message $rule.Message
        }
    }

    $recursiveUpdate = 'public\s+void\s+updateById\s*\(XxxEntity\s+entity\)\s*\{[\s\S]{0,300}?\bupdateById\s*\(entity\)\s*;'
    foreach ($match in [regex]::Matches($content, $recursiveUpdate)) {
        $line = 1 + ([regex]::Matches($content.Substring(0, $match.Index), "`n")).Count
        Add-Issue -Path $file.FullName -Line $line -Message '更新示例存在递归调用风险'
    }

    $unguardedUnlock = 'boolean\s+locked\s*=\s*[^;]+;\s*try\s*\{[\s\S]{0,200}?if\s*\(!locked\)'
    foreach ($match in [regex]::Matches($content, $unguardedUnlock)) {
        $line = 1 + ([regex]::Matches($content.Substring(0, $match.Index), "`n")).Count
        Add-Issue -Path $file.FullName -Line $line -Message '锁获取失败判断必须位于 try/finally 之前'
    }

    foreach ($link in [regex]::Matches($content, '\[[^\]]+\]\(([^)]+)\)')) {
        $target = $link.Groups[1].Value.Split(' ')[0].Trim('<', '>')
        if ($target -match '^(?:https?://|mailto:|#)') {
            continue
        }

        $targetPath = $target.Split('#')[0]
        if ([string]::IsNullOrWhiteSpace($targetPath)) {
            continue
        }

        $decodedPath = [System.Uri]::UnescapeDataString($targetPath)
        $resolvedPath = [System.IO.Path]::GetFullPath((Join-Path $file.DirectoryName $decodedPath))
        if (-not (Test-Path -LiteralPath $resolvedPath)) {
            $line = 1 + ([regex]::Matches($content.Substring(0, $link.Index), "`n")).Count
            Add-Issue -Path $file.FullName -Line $line -Message "Markdown 链接目标不存在: $targetPath"
        }
    }

    foreach ($block in [regex]::Matches($content, '(?ms)^```ya?ml\s*\r?\n(.*?)\r?\n```\s*$')) {
        $seen = @{}
        $blockStartLine = 1 + ([regex]::Matches($content.Substring(0, $block.Index), "`n")).Count
        $lines = $block.Groups[1].Value -split '\r?\n'

        for ($index = 0; $index -lt $lines.Count; $index++) {
            if ($lines[$index] -match '^([A-Za-z0-9_.-]+):(?:\s.*)?$') {
                $key = $Matches[1]
                if ($seen.ContainsKey($key)) {
                    Add-Issue -Path $file.FullName -Line ($blockStartLine + $index + 1) -Message "YAML 示例存在重复顶层键: $key"
                } else {
                    $seen[$key] = $true
                }
            }
        }
    }
    if ($file.Name -eq 'px-seata-spring-boot-starter.md') {
        $seataDefaults = @(
            @{ Pattern = 'namespace:\s*\$\{px\.nacos\.namespace\}'; Message = 'Seata 内置 namespace 当前为空字符串，不继承 px.nacos.namespace' },
            @{ Pattern = 'group:\s*\$\{px\.nacos\.group\}'; Message = 'Seata 内置 Nacos group 当前为 SEATA_GROUP' }
        )
        foreach ($rule in $seataDefaults) {
            foreach ($match in [regex]::Matches($content, $rule.Pattern, 'IgnoreCase')) {
                $line = 1 + ([regex]::Matches($content.Substring(0, $match.Index), "`n")).Count
                Add-Issue -Path $file.FullName -Line $line -Message $rule.Message
            }
        }
    }
}

$skillPath = Join-Path $root 'SKILL.md'
$moduleDirectory = Join-Path $root 'modules'
if ((Test-Path -LiteralPath $skillPath) -and (Test-Path -LiteralPath $moduleDirectory)) {
    $skillContent = Get-Content -LiteralPath $skillPath -Raw -Encoding UTF8
    $moduleFiles = @(Get-ChildItem -LiteralPath $moduleDirectory -File -Filter '*.md')
    $indexedModules = @(
        [regex]::Matches($skillContent, 'modules/([A-Za-z0-9-]+\.md)') |
            ForEach-Object { $_.Groups[1].Value } |
            Sort-Object -Unique
    )

    foreach ($moduleFile in $moduleFiles) {
        if ($indexedModules -notcontains $moduleFile.Name) {
            Add-Issue -Path $skillPath -Line 1 -Message "组件文档未在 SKILL.md 建立索引: $($moduleFile.Name)"
        }
    }

    foreach ($moduleName in $indexedModules) {
        $modulePath = Join-Path $moduleDirectory $moduleName
        if (-not (Test-Path -LiteralPath $modulePath)) {
            Add-Issue -Path $skillPath -Line 1 -Message "SKILL.md 索引的组件文档不存在: $moduleName"
        }
    }

    $moduleCountMatch = [regex]::Match($skillContent, '组件文档（`modules/`，(\d+) 份）')
    if ($moduleCountMatch.Success -and [int]$moduleCountMatch.Groups[1].Value -ne $moduleFiles.Count) {
        Add-Issue -Path $skillPath -Line 1 -Message "组件文档数量声明为 $($moduleCountMatch.Groups[1].Value)，实际为 $($moduleFiles.Count)"
    }
}

if ($issues.Count -gt 0) {
    Write-Host "Skill validation failed with $($issues.Count) issue(s):"
    $issues | Sort-Object | ForEach-Object { Write-Host "- $_" }
    exit 1
}

Write-Host "Skill validation passed: $($markdownFiles.Count) Markdown files checked."