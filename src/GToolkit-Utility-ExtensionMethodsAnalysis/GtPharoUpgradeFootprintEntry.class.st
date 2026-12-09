"
I am one way GT changes Pharo: kind #replacement, #inPlaceModification, #inPlaceAddition, #replacedPackage, #replacedPackageMethod, #classRedefinition, #removedByGt, #subclassOverride or #addedToBaseClass. origin is #gtAuthored, #fork or #pharo.
My source views compare GT's code with the old base method it replaces or overrides. isPragmaOnly tells a patch that is the old base method plus the gtPharoPatch: pragma.
"
Class {
	#name : #GtPharoUpgradeFootprintEntry,
	#superclass : #Object,
	#traits : 'TGtPharoUpgradeWithSources',
	#classTraits : 'TGtPharoUpgradeWithSources classTrait',
	#instVars : [
		'kind',
		'key',
		'gtRecord',
		'baseRecord',
		'overriddenKey',
		'origin',
		'repositoryName',
		'packageName',
		'keyTable'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeFootprintEntry class >> kinds [
	^ #(#replacement #inPlaceModification #inPlaceAddition #replacedPackage #replacedPackageMethod #classRedefinition #removedByGt #subclassOverride #addedToBaseClass)
]

{ #category : #private }
GtPharoUpgradeFootprintEntry class >> parse: aSourceOrNil [
	aSourceOrNil ifNil: [ ^ nil ].
	^ [ RBParser parseMethod: aSourceOrNil ] on: Error do: [ nil ]
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> baseRecord [
	^ baseRecord
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> baseRecord: aRecord [
	baseRecord := aRecord
]

{ #category : #printing }
GtPharoUpgradeFootprintEntry >> description [
	^ String
		streamContents: [ :s | 
			s nextPutAll: key asString.
			overriddenKey
				ifNotNil: [ s
						nextPutAll: ' overrides ';
						nextPutAll: overriddenKey ].
			self isNoOp ifTrue: [ s nextPutAll: ' (no-op: same source as the old base)' ].
			(kind = #replacedPackageMethod and: [ self isChangedFromBase not ])
				ifTrue: [ s nextPutAll: ' (same as the old base)' ].
			(kind = #classRedefinition and: [ gtRecord hasSameDefinitionAs: baseRecord ])
				ifTrue: [ s nextPutAll: ' (package or tag only)' ] ]
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> gtRecord [
	^ gtRecord
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> gtRecord: aRecord [
	gtRecord := aRecord
]

{ #category : #testing }
GtPharoUpgradeFootprintEntry >> hasPatchPragma [
	^ self patchArgument notNil
]

{ #category : #testing }
GtPharoUpgradeFootprintEntry >> isChangedFromBase [
	^ baseRecord isNil or: [ (gtRecord hasSameContentAs: baseRecord) not ]
]

{ #category : #testing }
GtPharoUpgradeFootprintEntry >> isNoOp [
	^ kind = #replacement and: [ gtRecord hasSameSourceAs: baseRecord ]
]

{ #category : #testing }
GtPharoUpgradeFootprintEntry >> isOverride [
	^ overriddenKey notNil
]

{ #category : #testing }
GtPharoUpgradeFootprintEntry >> isPragmaOnly [
	"GT's method is the old base method at the same key plus the gtPharoPatch: pragma, formatting and comments aside: it patches nothing. Reads both sources"

	| gtTree baseTree |
	(self hasPatchPragma and: [ baseRecord notNil and: [ keyTable notNil ] ])
		ifFalse: [ ^ false ].
	gtTree := self class parse: (keyTable textOf: key in: #gt).
	baseTree := self class parse: (keyTable textOf: key in: #old).
	(gtTree isNil or: [ baseTree isNil ]) ifTrue: [ ^ false ].
	gtTree
		pragmas: (gtTree pragmas reject: [ :each | each selector = #gtPharoPatch: ]).
	^ gtTree = baseTree
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> key [
	^ key
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> key: aKey [
	key := aKey
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> keyTable: aKeyTable [
	keyTable := aKeyTable
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> kind [
	^ kind
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> kind: aSymbol [
	kind := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> origin [
	^ origin
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> origin: aSymbol [
	origin := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> overriddenKey [
	^ overriddenKey
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> overriddenKey: aKey [
	overriddenKey := aKey
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> packageName [
	^ packageName
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> packageName: aSymbol [
	packageName := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> patchArgument [
	^ (gtRecord isKindOf: GtPharoUpgradeMethodRecord)
		ifTrue: [ gtRecord patchArgument ]
		ifFalse: [ nil ]
]

{ #category : #printing }
GtPharoUpgradeFootprintEntry >> printOn: aStream [
	aStream
		nextPutAll: kind;
		space;
		nextPutAll: self description
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> repositoryName [
	^ repositoryName
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> repositoryName: aString [
	repositoryName := aString
]

{ #category : #sources }
GtPharoUpgradeFootprintEntry >> sourceBaseKey [
	^ overriddenKey ifNil: [ key ]
]

{ #category : #sources }
GtPharoUpgradeFootprintEntry >> sourceKey [
	^ key
]

{ #category : #sources }
GtPharoUpgradeFootprintEntry >> sourceTable [
	"A package has no source; its name can also be a class name, as Beacon"

	^ self subject = #package ifTrue: [ nil ] ifFalse: [ keyTable ]
]

{ #category : #accessing }
GtPharoUpgradeFootprintEntry >> subject [
	| aRecord |
	aRecord := gtRecord ifNil: [ baseRecord ].
	(aRecord isKindOf: GtPharoUpgradeMethodRecord) ifTrue: [ ^ #method ].
	(aRecord isKindOf: GtPharoUpgradeClassRecord) ifTrue: [ ^ #class ].
	^ #package
]
