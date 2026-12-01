@{
    Severity     = @('Error', 'Warning')

    ExcludeRules = @(
        # Interactive tools: coloured host output is intentional (prompt, progress messages)
        'PSAvoidUsingWriteHost',
        # Script-level param blocks with -WhatIf are handled through $PSCmdlet
        'PSUseShouldProcessForStateChangingFunctions',
        # Plural nouns read better for scripts that act on many items (Remove-MergedBranches)
        'PSUseSingularNouns'
    )

    Rules        = @{
        PSUseCompatibleSyntax = @{
            Enable         = $true
            TargetVersions = @('5.1', '7.4')
        }
    }
}
