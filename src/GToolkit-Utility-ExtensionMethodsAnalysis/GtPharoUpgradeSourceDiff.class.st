"
I am the diff of the sources of two keys, each in one image role of a key table (#old, #gt, #new). The sources come from the images when a view asks for them (run 2 for a base image, then cached). An absent side is shown as an empty source, so an addition or a removal reads as a diff. I am different when one side is absent or the two sources differ (a method compared by its source key, a class by its definition).
"
Class {
	#name : #GtPharoUpgradeSourceDiff,
	#superclass : #Object,
	#instVars : [
		'table',
		'fromRole',
		'fromKey',
		'toRole',
		'toKey'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeSourceDiff class >> table: aKeyTable from: aRole key: aKey to: anotherRole key: anotherKey [
	^ self new
		setTable: aKeyTable
		from: aRole
		key: aKey
		to: anotherRole
		key: anotherKey
]

{ #category : #views }
GtPharoUpgradeSourceDiff >> diffStencil [
	^ GtDiffElementWithLabelStencil new
		fromLabelText: (self labelOf: fromRole key: fromKey);
		toLabelText: (self labelOf: toRole key: toKey);
		change: (GtDiffBuilder
				computeDifferencesFrom: (self fromText ifNil: [ '' ])
				to: (self toText ifNil: [ '' ])
				using: GtSmaCCDiffSplitter forPharo);
		styler: (GtCodeDiffRBTextStyler new isForWorkspace: false);
		yourself
]

{ #category : #accessing }
GtPharoUpgradeSourceDiff >> fromRecord [
	^ table recordAt: fromKey in: fromRole
]

{ #category : #accessing }
GtPharoUpgradeSourceDiff >> fromText [
	^ table textOf: fromKey in: fromRole
]

{ #category : #views }
GtPharoUpgradeSourceDiff >> gtDiffFor: aView [
	<gtView>
	^ self
		viewIn: aView
		title: 'Diff'
		priority: 1
		question: 'How do the two sources differ?'
]

{ #category : #testing }
GtPharoUpgradeSourceDiff >> isDifferent [
	"Decided from the snapshots, without fetching sources"

	| from to |
	from := self fromRecord.
	to := self toRecord.
	(from isNil and: [ to isNil ]) ifTrue: [ ^ false ].
	(from isNil or: [ to isNil ]) ifTrue: [ ^ true ].
	^ (from hasSameContentAs: to) not
]

{ #category : #accessing }
GtPharoUpgradeSourceDiff >> labelOf: aRole key: aKey [
	^ (table labelOf: aRole) , ': ' , aKey asString
		, ((table recordAt: aKey in: aRole) ifNil: [ ' (absent)' ] ifNotNil: [ '' ])
]

{ #category : #printing }
GtPharoUpgradeSourceDiff >> printOn: aStream [
	aStream
		nextPutAll: (self labelOf: fromRole key: fromKey);
		nextPutAll: ' -> ';
		nextPutAll: (self labelOf: toRole key: toKey)
]

{ #category : #initialization }
GtPharoUpgradeSourceDiff >> setTable: aKeyTable from: aRole key: aKey to: anotherRole key: anotherKey [
	table := aKeyTable.
	fromRole := aRole.
	fromKey := aKey.
	toRole := anotherRole.
	toKey := anotherKey
]

{ #category : #accessing }
GtPharoUpgradeSourceDiff >> toRecord [
	^ table recordAt: toKey in: toRole
]

{ #category : #accessing }
GtPharoUpgradeSourceDiff >> toText [
	^ table textOf: toKey in: toRole
]

{ #category : #views }
GtPharoUpgradeSourceDiff >> viewIn: aView title: aTitle priority: aNumber question: aQuestion [
	self isDifferent ifFalse: [ ^ aView empty ].
	^ aView explicit
		title: aTitle;
		priority: aNumber;
		question: aQuestion;
		stencil: [ self diffStencil ]
]
