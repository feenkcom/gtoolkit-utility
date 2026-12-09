"
I am an image given by a snapshot and a dictionary of sources, used by the examples.
"
Class {
	#name : #GtPharoUpgradeInMemoryImage,
	#superclass : #GtPharoUpgradeImage,
	#instVars : [
		'compileResults'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeInMemoryImage class >> snapshot: aSnapshot sources: aDictionary [
	^ self new
		label: aSnapshot label;
		snapshot: aSnapshot;
		initialSources: aDictionary;
		yourself
]

{ #category : #querying }
GtPharoUpgradeInMemoryImage >> codeQueryFor: someMethodRecords [
	| selected |
	selected := Dictionary new.
	someMethodRecords
		do: [ :each | 
			(self sources at: each key ifAbsent: [ nil ])
				ifNotNil: [ :aSource | selected at: each key put: aSource ] ].
	^ GtPharoUpgradeCodeQuery forSources: selected
]

{ #category : #accessing }
GtPharoUpgradeInMemoryImage >> compileResults: anArray [
	compileResults := anArray
]

{ #category : #'compile check' }
GtPharoUpgradeInMemoryImage >> compileResultsFor: aRequest [
	"The results the fixture gives, in the format of the compile check script"

	^ compileResults ifNil: [ #() ]
]

{ #category : #private }
GtPharoUpgradeInMemoryImage >> computeSnapshot [
	^ GtPharoUpgradeSnapshot new label: self label
]

{ #category : #private }
GtPharoUpgradeInMemoryImage >> fetchSourcesForKeys: aCollectionOfKeys [
	^ Dictionary new
]

{ #category : #accessing }
GtPharoUpgradeInMemoryImage >> initialSources: aDictionary [
	sources := aDictionary copy
]
