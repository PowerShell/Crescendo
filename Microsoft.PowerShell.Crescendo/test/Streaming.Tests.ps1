

Describe "The framework respects the streamoutput setting (these tests take a while)" -tags CI {
    BeforeAll {
        # Assigned here and not at the top of the file: Pester 5 and newer read the file to
        # discover the tests and run the bodies in their own scope, so a variable set at file
        # scope is gone by the time this BeforeAll runs, and these paths arrived as $null.
        $streamProxyFile = "$PSScriptRoot/assets/StreamProxy.json"
        $bulkProxyFile = "$PSScriptRoot/assets/BulkProxy.json"
        $streamProxy = Import-CommandConfiguration $streamProxyFile
        $bulkProxy = Import-CommandConfiguration $bulkProxyFile
        function New-StreamOutput {
            1..3 | foreach-object { [pscustomobject]@{ Value = $_; cTime = [datetime]::Now; oTime = [datetime]::new(0)}; Start-Sleep 2 }
        }
        $helpers = & (get-module Microsoft.PowerShell.Crescendo){ Get-CrescendoNativeErrorHelper }
        Invoke-Expression ($helpers -join "`n")
    }
    It "will stream when the handler is set for streaming" {
        Invoke-Expression $streamProxy
        $r = Invoke-StreamProxy2
        $durations = $r | foreach-object { $_.oTime - $_.cTime }
        $average = ($durations | measure-object -property totalmilliseconds -average ).Average
        $average | Should -BeLessThan 100 -Because "Average ($average) is greater than 100"
    }

    It "will bulk handle output when the handler is not set for streaming" {
        Invoke-Expression $bulkProxy
        $r = Invoke-StreamProxy1
        $durations = $r | foreach-object { $_.oTime - $_.cTime }
        $average = ($durations | measure-object -property totalmilliseconds -average ).Average
        $average | Should -BeGreaterThan 2000 -Because "Average ($average) is less than 2000"

    }

    
}
