"
I am the scratch class the compile-check example compiles its sources against in this image (GtPharoUpgradeSnapshotExamples>>#compileCheckScriptInThisImage). The script compiles without installing, so I keep only my slot and my one method.
"
Class {
	#name : #GtPharoUpgradeCompileScratch,
	#superclass : #Object,
	#instVars : [
		'known'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-Examples'
}

{ #category : #accessing }
GtPharoUpgradeCompileScratch >> known [
	^ known
]
