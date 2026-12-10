"
I am the status of one method with the gtPharoPatch: pragma: #originalUnchanged, #originalChanged, #originalRemoved, #equalToNewPharo or #noOriginal. A method without an original has a marker kind: #nonVersionMarker (no action), #compatibility (keep: a GT-only class, or an API for a Pharo older than the old base) or #staleMarker (review).
"
Class {
	#name : #GtPharoUpgradePatchStatus,
	#superclass : #Object,
	#traits : 'TGtPharoUpgradeWithSources',
	#classTraits : 'TGtPharoUpgradeWithSources classTrait',
	#instVars : [
		'record',
		'status',
		'originalKey',
		'markerKind',
		'keyTable'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradePatchStatus class >> allIn: aKeyTable [
	^ (((aKeyTable snapshotAt: #gt) methods select: [ :each | each hasPatchPragma ])
		collect: [ :each | self record: each in: aKeyTable ])
		sorted: [ :a :b | 
			a importance < b importance
				or: [ a importance = b importance and: [ a key <= b key ] ] ]
]

{ #category : #private }
GtPharoUpgradePatchStatus class >> isForOlderPharo: aPatchArgument than: anOldSnapshot [
	| versions major |
	major := anOldSnapshot majorVersion ifNil: [ ^ false ].
	versions := (aPatchArgument splitOn: 'Pharo') reject: [ :each | each isEmpty ].
	^ versions notEmpty
		and: [ versions
				allSatisfy: [ :each | (each allSatisfy: #isDigit) and: [ each asNumber < major ] ] ]
]

{ #category : #private }
GtPharoUpgradePatchStatus class >> markerKindOf: aRecord in: anOldSnapshot [
	"A pragma without an original is a non-version marker (#StrictComparison), a compatibility method (on a GT-only class, or for a Pharo older than the old base), or a stale marker"

	(aRecord patchArgument beginsWith: 'Pharo') ifFalse: [ ^ #nonVersionMarker ].
	(anOldSnapshot classAt: aRecord className) ifNil: [ ^ #compatibility ].
	(self isForOlderPharo: aRecord patchArgument than: anOldSnapshot)
		ifTrue: [ ^ #compatibility ].
	^ #staleMarker
]

{ #category : #'instance creation' }
GtPharoUpgradePatchStatus class >> record: aRecord in: aKeyTable [
	| old new original |
	old := aKeyTable snapshotAt: #old.
	new := aKeyTable snapshotAt: #new.
	original := (old methodAt: aRecord key)
			ifNil: [ (aKeyTable snapshotAt: #gt) inheritedMethodFor: aRecord in: old ].
	^ self new
		record: aRecord;
		keyTable: aKeyTable;
		originalKey: (original ifNotNil: [ original key ]);
		status: (self
				statusOf: aRecord
				original: original
				in: new);
		markerKind: (original ifNil: [ self markerKindOf: aRecord in: old ] ifNotNil: [ nil ]);
		yourself
]

{ #category : #private }
GtPharoUpgradePatchStatus class >> statusOf: aRecord original: anOriginalOrNil in: aNewSnapshot [
	| newOriginal |
	anOriginalOrNil ifNil: [ ^ #noOriginal ].
	newOriginal := aNewSnapshot methodAt: anOriginalOrNil key.
	newOriginal ifNil: [ ^ #originalRemoved ].
	(anOriginalOrNil key = aRecord key
		and: [ aRecord hasSameSourceAs: newOriginal ]) ifTrue: [ ^ #equalToNewPharo ].
	^ (anOriginalOrNil hasSameSourceAs: newOriginal)
		ifTrue: [ #originalUnchanged ]
		ifFalse: [ #originalChanged ]
]

{ #category : #accessing }
GtPharoUpgradePatchStatus class >> statusesByImportance [
	^ #(#originalChanged #originalRemoved #equalToNewPharo #originalUnchanged #noOriginal)
]

{ #category : #testing }
GtPharoUpgradePatchStatus >> hasNoOriginal [
	^ status = #noOriginal
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> importance [
	^ self class statusesByImportance indexOf: status
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> key [
	^ record key
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> keyTable: aKeyTable [
	keyTable := aKeyTable
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> markerKind [
	^ markerKind
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> markerKind: aSymbolOrNil [
	markerKind := aSymbolOrNil
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> originalKey [
	^ originalKey
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> originalKey: aKey [
	originalKey := aKey
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> packageName [
	^ record packageName
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> patchArgument [
	^ record patchArgument
]

{ #category : #printing }
GtPharoUpgradePatchStatus >> printOn: aStream [
	aStream
		nextPutAll: status;
		space;
		print: record.
	markerKind
		ifNotNil: [ aStream
				nextPutAll: ' (';
				nextPutAll: markerKind;
				nextPutAll: ')' ]
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> record [
	^ record
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> record: aRecord [
	record := aRecord
]

{ #category : #sources }
GtPharoUpgradePatchStatus >> sourceBaseKey [
	^ originalKey ifNil: [ record key ]
]

{ #category : #sources }
GtPharoUpgradePatchStatus >> sourceKey [
	^ record key
]

{ #category : #sources }
GtPharoUpgradePatchStatus >> sourceTable [
	^ keyTable
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> status [
	^ status
]

{ #category : #accessing }
GtPharoUpgradePatchStatus >> status: aSymbol [
	status := aSymbol
]
