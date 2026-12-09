"
I am one finding of a rule on one row of the key table: the risk (see risks, most severe first), the rule, the row key, the related key (callee, override, super sender, GT patch), the footprint key the finding belongs to, the root cause the workbench groups by, and for a compile problem the detail. A Renamed #overwritesTargetMethod also keeps the Pharo method it overwrites on the alias target (overwrittenKey), and the views show that source next to GT's.
My identity (risk, rule, key, related key, and the detail when there is one) is the only identity of a finding: identity sets in the examples and the stable finding id of the workbench (the identity in five fields, '-' for nil) come from it.
The failing risks make the Upgrade check fail; of Renamed only #overwritesTargetMethod and #redefinitionOfRenamedClass fail (class-side failingRenamedRuleNames). My views diff only sources of the same key, or label both.
"
Class {
	#name : #GtPharoUpgradeImpact,
	#superclass : #Object,
	#traits : 'TGtPharoUpgradeWithSources',
	#classTraits : 'TGtPharoUpgradeWithSources classTrait',
	#instVars : [
		'risk',
		'ruleName',
		'row',
		'relatedKey',
		'overwrittenKey',
		'footprintKey',
		'rootCause',
		'detail',
		'reason'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeImpact class >> failingRenamedRuleNames [
	"GT silently changes Pharo's code only in these; the other renames stay visible without failing, because later Pharo versions remove the aliases"

	^ #(#overwritesTargetMethod #redefinitionOfRenamedClass)
]

{ #category : #accessing }
GtPharoUpgradeImpact class >> failingRisks [
	^ #(#conflict #lostChange #lostAddition #broken #renamed #inheritedNow)
]

{ #category : #accessing }
GtPharoUpgradeImpact class >> risks [
	^ #(#conflict #lostChange #lostAddition #broken #renamed #inheritedNow #shadowing #drift #deprecated #indirect #backport)
]

{ #category : #sources }
GtPharoUpgradeImpact >> compiledMethodInGt [
	"The GT code at stake, which for an indirect impact or an override is not the method at the Pharo key"

	^ self gtKey ifNotNil: [ :aKey | row table compiledMethodInGtAt: aKey ]
]

{ #category : #accessing }
GtPharoUpgradeImpact >> detail: aString [
	detail := aString
]

{ #category : #views }
GtPharoUpgradeImpact >> diffViewIn: aView title: aTitle priority: aNumber question: aQuestion from: aRole key: aKey to: anotherRole key: anotherKey [
	^ (self sourceTable
		sourceDiffFrom: aRole
		key: aKey
		to: anotherRole
		key: anotherKey)
		viewIn: aView
		title: aTitle
		priority: aNumber
		question: aQuestion
]

{ #category : #accessing }
GtPharoUpgradeImpact >> findingId [
	"Stable across runs: the identity in five fields, names only, no object identity"

	| fields |
	fields := self identity , (Array new: 5 - self identity size).
	^ '/'
		join: (fields collect: [ :each | each ifNil: [ '-' ] ifNotNil: [ each asString ] ])
]

{ #category : #accessing }
GtPharoUpgradeImpact >> footprintKey [
	^ footprintKey ifNil: [ relatedKey ifNil: [ row key ] ]
]

{ #category : #accessing }
GtPharoUpgradeImpact >> footprintKey: aKey [
	footprintKey := aKey
]

{ #category : #accessing }
GtPharoUpgradeImpact >> gtClassName [
	^ self gtRecord
		ifNotNil: [ :aRecord | 
			(GtPharoUpgradeMethodRecord isMethodKey: aRecord key)
				ifTrue: [ aRecord className ]
				ifFalse: [ aRecord name ] ]
]

{ #category : #accessing }
GtPharoUpgradeImpact >> gtKey [
	^ relatedKey ifNil: [ (row isPresentIn: #gt) ifTrue: [ row key ] ]
]

{ #category : #accessing }
GtPharoUpgradeImpact >> gtRecord [
	^ self gtKey ifNotNil: [ :aKey | row table recordAt: aKey in: #gt ]
]

{ #category : #views }
GtPharoUpgradeImpact >> gtRelatedFor: aView [
	<gtView>
	relatedKey ifNil: [ ^ aView empty ].
	overwrittenKey
		ifNotNil: [ ^ self
				diffViewIn: aView
				title: 'Overwritten Pharo method vs GT'
				priority: 2
				question: 'How does GT''s method differ from the new Pharo method it overwrites through the rename?'
				from: #new
				key: overwrittenKey
				to: #gt
				key: relatedKey ].
	ruleName = #indirect
		ifTrue: [ ^ self
				diffViewIn: aView
				title: 'Callee: old Pharo vs GT'
				priority: 5
				question: 'How does GT replace the method the changed Pharo method sends?'
				from: #old
				key: relatedKey
				to: #gt
				key: relatedKey ].
	row isClass ifTrue: [ ^ aView empty ].
	^ self
		diffViewIn: aView
		title: 'Pharo method vs GT code'
		priority: 5
		question: 'How does the GT code that depends on this Pharo method differ from it?'
		from: ((row isPresentIn: #new) ifTrue: [ #new ] ifFalse: [ #old ])
		key: row key
		to: #gt
		key: relatedKey
]

{ #category : #views }
GtPharoUpgradeImpact >> gtSourcesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Sources';
		priority: 1;
		question: 'Which sources does this impact involve?';
		items: [ self labelledTexts ];
		column: 'Image and key'
			text: [ :each | each key ]
			width: 260;
		column: 'Source' text: [ :each | each value ]
]

{ #category : #comparing }
GtPharoUpgradeImpact >> identity [
	"The one identity of a finding: the finding id is this identity as text. The detail tells apart two compile problems of one method"

	^ detail
		ifNil: [ {risk.
				ruleName.
				self key.
				relatedKey} ]
		ifNotNil: [ {risk.
				ruleName.
				self key.
				relatedKey.
				detail} ]
]

{ #category : #testing }
GtPharoUpgradeImpact >> isFailing [
	risk = #renamed
		ifTrue: [ ^ self class failingRenamedRuleNames includes: ruleName ].
	^ self class failingRisks includes: risk
]

{ #category : #accessing }
GtPharoUpgradeImpact >> key [
	^ row key
]

{ #category : #grouping }
GtPharoUpgradeImpact >> keyClassName [
	"The class of the GT code at stake (gtKey), else of the row: for an override of a removed method, the overriding class, not the class of key"

	^ self gtClassName ifNil: [ row className ]
]

{ #category : #sources }
GtPharoUpgradeImpact >> labelledTexts [
	| result |
	result := OrderedCollection new.
	self sourceKeys
		do: [ :aKey | 
			#(#old #new #gt)
				do: [ :aRole | 
					(self textOf: aKey in: aRole)
						ifNotNil: [ :aText | result add: ((self sourceTable labelOf: aRole) , ': ' , aKey asString) -> aText ] ] ].
	^ result
]

{ #category : #accessing }
GtPharoUpgradeImpact >> overwrittenKey [
	"The Pharo method that GT's code overwrites through a rename, or nil"

	^ overwrittenKey
]

{ #category : #accessing }
GtPharoUpgradeImpact >> overwrittenKey: aKey [
	overwrittenKey := aKey
]

{ #category : #accessing }
GtPharoUpgradeImpact >> packageName [
	"The package of the GT code at stake, else the package of the row in the bases"

	self gtRecord ifNotNil: [ :aRecord | ^ aRecord packageName ].
	^ row basePackageNames
		ifEmpty: [ nil ]
		ifNotEmpty: [ :someNames | someNames asSortedCollection first ]
]

{ #category : #printing }
GtPharoUpgradeImpact >> printOn: aStream [
	aStream
		nextPutAll: risk;
		nextPutAll: ' (';
		nextPutAll: ruleName;
		nextPutAll: ') ';
		nextPutAll: self key asString.
	relatedKey
		ifNotNil: [ aStream
				nextPutAll: ' -> ';
				nextPutAll: relatedKey ]
]

{ #category : #accessing }
GtPharoUpgradeImpact >> reason [
	^ reason
]

{ #category : #accessing }
GtPharoUpgradeImpact >> reason: aString [
	reason := aString
]

{ #category : #accessing }
GtPharoUpgradeImpact >> relatedKey [
	^ relatedKey
]

{ #category : #accessing }
GtPharoUpgradeImpact >> relatedKey: aKey [
	relatedKey := aKey
]

{ #category : #accessing }
GtPharoUpgradeImpact >> risk [
	^ risk
]

{ #category : #accessing }
GtPharoUpgradeImpact >> risk: aSymbol [
	risk := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeImpact >> riskRank [
	^ self class risks indexOf: risk
]

{ #category : #accessing }
GtPharoUpgradeImpact >> rootCause [
	"What the work list groups by: one rename, one removed method or class, one missing selector is one item"

	^ rootCause ifNil: [ self key ]
]

{ #category : #accessing }
GtPharoUpgradeImpact >> rootCause: aString [
	rootCause := aString
]

{ #category : #accessing }
GtPharoUpgradeImpact >> row [
	^ row
]

{ #category : #accessing }
GtPharoUpgradeImpact >> row: aRow [
	row := aRow
]

{ #category : #accessing }
GtPharoUpgradeImpact >> ruleName [
	^ ruleName
]

{ #category : #accessing }
GtPharoUpgradeImpact >> ruleName: aSymbol [
	ruleName := aSymbol
]

{ #category : #sources }
GtPharoUpgradeImpact >> sourceKey [
	^ row key
]

{ #category : #sources }
GtPharoUpgradeImpact >> sourceKeys [
	| keys |
	keys := OrderedCollection with: row key.
	relatedKey ifNotNil: [ keys add: relatedKey ].
	overwrittenKey ifNotNil: [ keys add: overwrittenKey ].
	^ keys
]

{ #category : #sources }
GtPharoUpgradeImpact >> sourceTable [
	^ row table
]

{ #category : #sources }
GtPharoUpgradeImpact >> textOf: aKey in: aRole [
	^ self sourceTable textOf: aKey in: aRole
]

{ #category : #'work list' }
GtPharoUpgradeImpact >> workListChildren [
	^ #()
]

{ #category : #'work list' }
GtPharoUpgradeImpact >> workListCount [
	^ 1
]

{ #category : #'work list' }
GtPharoUpgradeImpact >> workListLabel [
	^ self printString
]

{ #category : #'work list' }
GtPharoUpgradeImpact >> workListNote [
	^ reason
]
