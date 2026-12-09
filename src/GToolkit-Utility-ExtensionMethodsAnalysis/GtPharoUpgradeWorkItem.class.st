"
I am one item of the port work list: the impacts that share one root cause (one rename, one removed class or method, one missing selector, one send not understood, one GT patch with changed callers), with the load phase in which they bite first, the GT repositories that own the code, and the version-specific GT code linked to them.
"
Class {
	#name : #GtPharoUpgradeWorkItem,
	#superclass : #Object,
	#instVars : [
		'rootCause',
		'impacts',
		'phase',
		'owners',
		'versionItems'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeWorkItem class >> rootCause: aRootCause impacts: someImpacts phase: aPhase owners: someOwners versionItems: someVersionItems [
	^ self new
		setRootCause: aRootCause
		impacts: someImpacts
		phase: aPhase
		owners: someOwners
		versionItems: someVersionItems
]

{ #category : #views }
GtPharoUpgradeWorkItem >> gtImpactsFor: aView [
	<gtView>
	^ (self impacts gtItemsFor: aView)
		title: 'Findings';
		question: 'Which findings does this root cause produce, and why?';
		yourself
]

{ #category : #accessing }
GtPharoUpgradeWorkItem >> impacts [
	^ GtPharoUpgradeImpactGroup title: rootCause asString items: impacts
]

{ #category : #accessing }
GtPharoUpgradeWorkItem >> owners [
	^ owners
]

{ #category : #accessing }
GtPharoUpgradeWorkItem >> phase [
	^ phase
]

{ #category : #printing }
GtPharoUpgradeWorkItem >> printOn: aStream [
	aStream
		nextPutAll: rootCause asString;
		nextPutAll: ' (';
		print: impacts size;
		nextPutAll: ' findings, phase ';
		print: phase;
		nextPut: $)
]

{ #category : #accessing }
GtPharoUpgradeWorkItem >> risks [
	^ (impacts collect: [ :each | each risk ]) asSet asSortedCollection asArray
]

{ #category : #accessing }
GtPharoUpgradeWorkItem >> rootCause [
	^ rootCause
]

{ #category : #initialization }
GtPharoUpgradeWorkItem >> setRootCause: aRootCause impacts: someImpacts phase: aPhase owners: someOwners versionItems: someVersionItems [
	rootCause := aRootCause.
	impacts := someImpacts asArray.
	phase := aPhase.
	owners := someOwners.
	versionItems := someVersionItems
]

{ #category : #accessing }
GtPharoUpgradeWorkItem >> versionItems [
	^ versionItems
]

{ #category : #'work list' }
GtPharoUpgradeWorkItem >> workListChildren [
	^ impacts
]

{ #category : #'work list' }
GtPharoUpgradeWorkItem >> workListCount [
	^ impacts size
]

{ #category : #'work list' }
GtPharoUpgradeWorkItem >> workListLabel [
	^ rootCause asString
]

{ #category : #'work list' }
GtPharoUpgradeWorkItem >> workListNote [
	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: (' ' join: self risks).
			aStream
				nextPutAll: ' | ';
				nextPutAll: (', ' join: owners).
			versionItems
				ifNotEmpty: [ aStream
						nextPutAll: ' | version-specific code: ';
						print: versionItems size ] ]
]
