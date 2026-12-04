Describe "Schema tests" {
	BeforeDiscovery {
		# The xPath list further down feeds -TestCases, which Pester reads while it discovers the
		# tests. The types the list is built from therefore have to be looked up here. Read in
		# BeforeAll they are $null at discovery, and the two Its below generate no tests at all.
		$module = Get-Module Microsoft.PowerShell.Crescendo
		$commandObject = & $module {[command]}
		$parameterObject = & $module {[parameterinfo]}
		$usageObject = & $module {[usageinfo]}
		$exampleObject = & $module {[exampleinfo]}
		$outputObject = & $module {[outputhandler]}
		$elevationObject = & $module {[elevation]}
	}

	BeforeAll {
		$module = Get-Module Microsoft.PowerShell.Crescendo
		$schemaPath = Join-Path -Path $module.ModuleBase -ChildPath Schemas -AdditionalChildPath 2022-06
		$schemaObject = Get-Content $schemaPath | ConvertFrom-Json
		# convert the schema to xml to make it easier to query
		$schemaXml = [xml][newtonsoft.json.jsonconvert]::DeserializeXNode((get-content -raw $schemaPath), "Root").ToString()

	}

	Context 'Each element should have a description' {
		BeforeDiscovery {
			$xPath = @()
			$cmdXPath = "/Root/definitions/command"
			$xPath += $cmdXPath
			$xPath += $commandObject.GetProperties().Name.foreach({"$cmdXPath/properties/$_"})

			$usageXPath = "/Root/definitions/command/properties/Usage"
			$xPath += $usageXPath
			$xPath += $usageObject.GetProperties().Name.foreach({"$usageXPath/properties/$_"})

			$exampleXPath = "/Root/definitions/command/properties/Examples"
			$xPath += $exampleXPath
			$xPath += $exampleObject.GetProperties().Name.foreach({"$exampleXPath/items/properties/$_"})

			$outputXPath = "/Root/definitions/command/properties/OutputHandlers"
			$xPath += $outputXPath
			$xPath += $outputObject.GetProperties().Name.foreach({"$outputXPath/items/properties/$_"})

			$elevationXPath = "/Root/definitions/command/properties/Elevation"
			$xPath += $elevationXPath
			$xPath += $elevationObject.GetProperties().Name.foreach({"$elevationXPath/properties/$_"})

			$parameterXPath = "/Root/definitions/parameter"
			$xPath += $parameterXPath
			$xPath += $parameterObject.GetProperties().Name.foreach({"$parameterXPath/properties/$_"})
			$testCases = $xPath | ForEach-Object { @{ path = $_ } }
		}

		It "A description should be found for '<path>'." -TestCases $testCases {
			param ($path)
			$schemaXml.SelectSingleNode($path).description | Should -Not -BeNullOrEmpty
		}

		It "Each description for '<path>' should end with a period." -TestCases $testCases {
			param ($path)
            $description = $schemaXml.SelectSingleNode($path).description
            $description[-1] | Should -Be "." -Because "'$description' missing ."
		}

	}

}
