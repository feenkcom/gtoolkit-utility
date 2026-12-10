"
I build a GtPharoUpgradeImpactReport from explicit inputs: old base, new base, GT image, package origins. Defaults: the old base from SystemVersion current, the running image, the GToolkit origins.
"
Class {
	#name : #GtPharoUpgradeImpactReportBuilder,
	#superclass : #Object,
	#instVars : [
		'oldBase',
		'newBase',
		'gtImage',
		'origin',
		'analyzerSetup',
		'timings'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeImpactReportBuilder class >> forCurrentImageToBuild: aBuildNumber sha: aShaString [
	^ self new
		newBase: (GtPharoUpgradeBaseImage
				major: SystemVersion current major
				build: aBuildNumber
				sha: aShaString);
		build
]

{ #category : #building }
GtPharoUpgradeImpactReportBuilder >> analyzerFor: aKeyTable [
	| analyzer |
	analyzer := GtPharoUpgradeImpactAnalyzer table: aKeyTable.
	analyzerSetup ifNotNil: [ analyzerSetup value: analyzer ].
	^ analyzer
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> analyzerSetup: aBlock [
	"aBlock receives the analyzer before the rules run, e.g. to change its limits or add a rule"

	analyzerSetup := aBlock
]

{ #category : #building }
GtPharoUpgradeImpactReportBuilder >> build [
	| diff footprint table |
	timings := OrderedDictionary new.
	self measure: #oldBaseSnapshot during: [ self oldBase snapshot ].
	self measure: #newBaseSnapshot during: [ self newBase snapshot ].
	self measure: #gtImageSnapshot during: [ self gtImage snapshot ].
	self origin oldBasePackages: self oldBase snapshot packages.
	diff := self
			measure: #pharoDiff
			during: [ GtPharoUpgradeDiff from: self oldBase snapshot to: self newBase snapshot ].
	self
		measure: #formattingOnly
		during: [ diff markFormattingOnlyFrom: self oldBase to: self newBase ].
	footprint := self
			measure: #gtFootprint
			during: [ GtPharoUpgradeFootprint
					base: self oldBase snapshot
					gt: self gtImage snapshot
					origin: self origin ].
	table := self
			measure: #keyTable
			during: [ self keyTableFor: diff footprint: footprint ].
	self
		measure: #codeQuery
		during: [ table codeQuery: (self gtImage codeQueryFor: table gtChangedMethods values) ].
	self measure: #dependenceSurface during: [ table addDependenceSurfaceRows ].
	self
		measure: #compileCheck
		during: [ table compileCheck: (self compileCheckFor: table) ].
	^ GtPharoUpgradeImpactReport
		analyzer: (self analyzerFor: table)
		timings: timings
]

{ #category : #building }
GtPharoUpgradeImpactReportBuilder >> compileCheckFor: aKeyTable [
	^ (GtPharoUpgradeCompileCheck table: aKeyTable)
		runIn: self oldBase as: #old;
		runIn: self newBase as: #new;
		yourself
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> gtImage [
	^ gtImage ifNil: [ gtImage := GtPharoUpgradeRunningImage current ]
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> gtImage: anImage [
	gtImage := anImage
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> images [
	^ OrderedDictionary new
		at: #old put: self oldBase;
		at: #gt put: self gtImage;
		at: #new put: self newBase;
		yourself
]

{ #category : #building }
GtPharoUpgradeImpactReportBuilder >> keyTableFor: aDiff footprint: aFootprint [
	^ GtPharoUpgradeKeyTable
		images: self images
		origin: self origin
		diff: aDiff
		footprint: aFootprint
]

{ #category : #building }
GtPharoUpgradeImpactReportBuilder >> measure: aName during: aBlock [
	| result |
	timings at: aName put: [ result := aBlock value ] timeToRun.
	^ result
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> newBase [
	^ newBase
		ifNil: [ self
				error: 'Give the new base image: newBase: (GtPharoUpgradeBaseImage build: <build> sha: <sha>)' ]
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> newBase: anImage [
	newBase := anImage
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> oldBase [
	^ oldBase ifNil: [ oldBase := GtPharoUpgradeBaseImage forCurrentImage ]
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> oldBase: anImage [
	oldBase := anImage
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> origin [
	^ origin ifNil: [ origin := GtPharoUpgradeOrigin forGToolkit ]
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> origin: anOrigin [
	origin := anOrigin
]

{ #category : #accessing }
GtPharoUpgradeImpactReportBuilder >> suggestedReportName [
	^ GtPharoUpgradeImpactReport
		suggestedReportNameFrom: self oldBase
		to: self newBase
]
