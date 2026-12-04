Describe "Will return just argument array when configured" -tags CI {
    BeforeAll {
        # Assigned here and not at the top of the file: Pester 5 and newer read the file to
        # discover the tests and run the bodies in their own scope, so a variable set at file
        # scope is gone by the time this BeforeAll runs, and these paths arrived as $null.
        $ArgProxyFile1 = "$PSScriptRoot/assets/ArgProxy.noParam1.json"
        $ArgProxyFile2 = "$PSScriptRoot/assets/ArgProxy.noParam2.json"
        $ArgProxyFile3 = "$PSScriptRoot/assets/ArgProxy.withParam.json"
        $proxy1 = Import-CommandConfiguration $ArgProxyFile1
        $proxy2 = Import-CommandConfiguration $ArgProxyFile2
        $proxy3 = Import-CommandConfiguration $ArgProxyFile3
    }

    It "will return no arguments when no parameters are configured and no original elements" {
        invoke-expression $proxy1.ToString()
        $result = Invoke-ArgReturn1
        $result | Should -BeNullOrEmpty
    }

    It "will return only non-parameter arguments when no parameters are configured and there are original elements" {
        invoke-expression $proxy2.ToString()
        $result = Invoke-ArgReturn2
        $result | Should -Be @("--arg1","--arg2","--arg3")
    }

    It "will return arguments in the proper order when parameters are configured and there are original elements" {
        invoke-expression $proxy3.ToString()
        $result = Invoke-ArgReturn3 -Zap ThisIsZap -Zip ThisIsZip -Zup ThisIsZup
        $result | Should -Be @("--arg1","--arg2","--arg3","--zup","ThisIsZup","--zip","ThisIsZip","--zap","ThisIsZap")
    }


}
