Describe "The help content for the proxy function is correct" -tags CI {
    BeforeAll {
        invoke-expression (Import-CommandConfiguration assets/FullProxy.json).ToString()
        $commandInfo = Get-Command invoke-thing1
        $helpInfo = Get-Help -Full Invoke-Thing1
        $proxyData = (Get-Content "${PSScriptRoot}/assets/FullProxy.json" | ConvertFrom-Json).Commands        
    }
    AfterAll {
        remove-item function:"invoke-thing1"
    }
    
    Context "The help content is correct" {
        It "The name is correct" {
            $name = @($proxyData.Verb;$proxyData.Noun) -join "-"
            $helpInfo.Name | Should -BeExactly $name
        }
        It "The syntax statement is correct" {
            [string]$syntax = (Get-Command Invoke-Thing1 -Syntax).Trim()
            [string]$helpSyntax = ($helpInfo.Syntax | out-string).trim()
            $helpSyntax | Should -Be $syntax
        }
        It "The description is correct" {
            $helpInfo.description.Text | Should -BeExactly $proxyData.description
        }
        It "The synopsis is correct" {
            $helpInfo.synopsis | Should -BeExactly $proxyData.Usage.Synopsis
        }
        It "The help links are correct" {
            $helpLinks = ($helpInfo.RelatedLinks|out-string).trim()
            $expectedLinks = ($proxyData.HelpLinks|out-string).trim()
            $helpLinks | Should -Be $expectedLinks
        }
        It "The parameter count is correct" {
            $helpParameterCount = $helpInfo.Parameters.Parameter.count
            $expectedCount = $proxyData.Parameters.Count
            $helpParameterCount | Should -Be $expectedCount
        }
    }

    Context "The command info data" {
        BeforeDiscovery {
            # Only the property names can be known at discovery, which is when -TestCases is
            # read. The observed and the expected value are both computed from the generated
            # proxy, so they are looked up in BeforeAll and the test body pairs them up by
            # name. Built in a BeforeAll the list is $null at discovery and this It generated
            # no tests at all.
            $testCases = @(
                @{ Name = "Name" }
                @{ Name = "Verb" }
                @{ Name = "Noun" }
                @{ Name = "Parameter1Name" }
                @{ Name = "Parameter1Alias" }
                @{ Name = "Parameter1IsMandatory" }
                @{ Name = "Parameter1ValidValues" }
                @{ Name = "Parameter1ValidLength" }
                @{ Name = "Parameter1SetName" }
                @{ Name = "Parameter2SetName" }
                @{ Name = "Parameter2Name" }
                @{ Name = "Parameter2Alias" }
                @{ Name = "Parameter2IsMandatory" }
            )
        }

        BeforeAll {
            $observed = @{
                "Name" = $commandInfo.Name
                "Verb" = $commandInfo.Verb
                "Noun" = $commandInfo.Noun
                "Parameter1Name" = $commandinfo.parameters['Parameter1'].Name
                "Parameter1Alias" = $commandinfo.parameters['Parameter1'].Aliases
                "Parameter1IsMandatory" = $commandinfo.parameters['Parameter1'].Attributes.Mandatory
                "Parameter1ValidValues" = $commandinfo.parameters['Parameter1'].Attributes.ValidValues
                "Parameter1ValidLength" = $commandInfo.parameters['Parameter1'].attributes[2].Foreach({$_.MinLength;$_.MaxLength})
                "Parameter1SetName" = $commandinfo.parameters['Parameter1'].Attributes[0].parametersetname
                "Parameter2SetName" = $commandinfo.parameters['Parameter2'].Attributes[0].parametersetname
                "Parameter2Name" = $commandinfo.parameters['Parameter2'].Name
                "Parameter2Alias" = $commandinfo.parameters['Parameter2'].Aliases
                "Parameter2IsMandatory" = $commandinfo.parameters['Parameter2'].Attributes.Mandatory
            }

            $expected = @{
                "Name" = "Invoke-Thing1"
                "Verb" = $proxyData.Verb
                "Noun" = $proxyData.Noun
                "Parameter1Name" = $proxyData.Parameters[0].Name
                "Parameter1Alias" = $proxyData.Parameters[0].aliases
                "Parameter1IsMandatory" = $proxyData.Parameters[0].Mandatory
                "Parameter1ValidValues" = @("one","two")
                "Parameter1ValidLength" = @(1,10)
                "Parameter1SetName" = $proxyData.parameters[0].ParameterSetName
                "Parameter2SetName" = $proxyData.parameters[1].ParameterSetName
                "Parameter2Name" = $proxyData.Parameters[1].Name
                "Parameter2Alias" = $proxyData.Parameters[1].aliases
                "Parameter2IsMandatory" = $proxyData.Parameters[1].Mandatory
            }
        }

        It "Property '<Name>' has the expected value" -TestCases $testCases {
            param ( [string]$Name )
            [string]$observed[$Name] | Should -Be ([string]$expected[$Name])
        }
    }

    Context "Testing proxy operation" {
        BeforeAll {
            Set-Content -Path TESTDRIVE:/file1 -Value "This is a test"
            Set-Content -Path TESTDRIVE:/file2 -Value "This is another test"
            New-Item -Type Directory -Path TESTDRIVE:/output
            Set-Content -Path TESTDRIVE:/output/proxyoutput.txt -Value "dummy output" # set dummy content so the lists are the same
            # get the error helpers
            $helpers = & (get-module Microsoft.PowerShell.Crescendo){ Get-CrescendoNativeErrorHelper }
            Invoke-Expression ($helpers -join "`n")
            If ( $IsWindows ) {
                $configuration = (Import-CommandConfiguration "$PSScriptRoot/assets/Dir.Proxy.json")
                $commandName = $configuration.FunctionName
                Invoke-Expression $configuration.ToString()
                cmd /c dir $TESTDRIVE > $TESTDRIVE/output/nativeoutput.txt
            }
            else {
                $configuration = (Import-CommandConfiguration "$PSScriptRoot/assets/ls.proxy.json")
                $commandName = $configuration.FunctionName
                Invoke-Expression $configuration.ToString()
                /bin/ls -l $TESTDRIVE > $TESTDRIVE/output/nativeoutput.txt
            }
            & $commandName -Detail -Path $TESTDRIVE > TESTDRIVE:/output/proxyoutput.txt
        }

        It "the proxy should produce the same results as the native app" {
            $expected = Get-Content TESTDRIVE:/output/nativeoutput.txt
            $observed = Get-Content TESTDRIVE:/output/proxyoutput.txt
            $expected | Should -Be $observed
        }
    }
}
