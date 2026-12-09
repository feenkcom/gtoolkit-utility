"
I am one change of the Pharo diff: kind #added, #removed, #modified (or #definitionChanged for a class), subject #method, #class or #package.
My grade says how real I am: #real, #formattingOnly (equal ASTs, from the run 2 sources) or #packageOnly (same content, other package or tag). Only #real changes raise risks; the other two stay visible in the diff.
"
Class {
	#name : #GtPharoUpgradeChange,
	#superclass : #Object,
	#traits : 'TGtPharoUpgradeWithSources',
	#classTraits : 'TGtPharoUpgradeWithSources classTrait',
	#instVars : [
		'kind',
		'subject',
		'key',
		'oldRecord',
		'newRecord',
		'grade',
		'keyTable'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeChange class >> from: anOldRecord to: aNewRecord subject: aSubject key: aKey [
	| grade |
	grade := self gradeFrom: anOldRecord to: aNewRecord.
	grade ifNil: [ ^ nil ].
	^ (self
		kind: (anOldRecord
				ifNil: [ #added ]
				ifNotNil: [ aNewRecord ifNil: [ #removed ] ifNotNil: [ #modified ] ])
		subject: aSubject
		key: aKey
		old: anOldRecord
		new: aNewRecord)
		grade: grade;
		yourself
]

{ #category : #grades }
GtPharoUpgradeChange class >> gradeFrom: anOldRecord to: aNewRecord [
	(anOldRecord isNil or: [ aNewRecord isNil ]) ifTrue: [ ^ #real ].
	(anOldRecord hasSameContentAs: aNewRecord) ifFalse: [ ^ #real ].
	(anOldRecord hasSamePlaceAs: aNewRecord) ifFalse: [ ^ #packageOnly ].
	^ nil
]

{ #category : #'instance creation' }
GtPharoUpgradeChange class >> kind: aKind subject: aSubject key: aKey old: anOldRecord new: aNewRecord [
	^ self new
		kind: aKind;
		subject: aSubject;
		key: aKey;
		oldRecord: anOldRecord;
		newRecord: aNewRecord;
		yourself
]

{ #category : #printing }
GtPharoUpgradeChange >> description [
	^ kind , ' ' , subject , ' ' , key asString
		, (self isReal ifTrue: [ '' ] ifFalse: [ ' (' , self grade , ')' ])
]

{ #category : #accessing }
GtPharoUpgradeChange >> grade [
	^ grade ifNil: [ #real ]
]

{ #category : #accessing }
GtPharoUpgradeChange >> grade: aSymbol [
	grade := aSymbol
]

{ #category : #testing }
GtPharoUpgradeChange >> isClass [
	^ subject = #class
]

{ #category : #testing }
GtPharoUpgradeChange >> isMethod [
	^ subject = #method
]

{ #category : #testing }
GtPharoUpgradeChange >> isReal [
	^ self grade = #real
]

{ #category : #accessing }
GtPharoUpgradeChange >> key [
	^ key
]

{ #category : #accessing }
GtPharoUpgradeChange >> key: aKey [
	key := aKey
]

{ #category : #accessing }
GtPharoUpgradeChange >> keyTable: aKeyTable [
	keyTable := aKeyTable
]

{ #category : #accessing }
GtPharoUpgradeChange >> kind [
	^ kind
]

{ #category : #accessing }
GtPharoUpgradeChange >> kind: aSymbol [
	kind := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeChange >> kindAndSubject [
	^ kind , ' ' , subject
]

{ #category : #accessing }
GtPharoUpgradeChange >> newRecord [
	^ newRecord
]

{ #category : #accessing }
GtPharoUpgradeChange >> newRecord: aRecord [
	newRecord := aRecord
]

{ #category : #accessing }
GtPharoUpgradeChange >> oldRecord [
	^ oldRecord
]

{ #category : #accessing }
GtPharoUpgradeChange >> oldRecord: aRecord [
	oldRecord := aRecord
]

{ #category : #accessing }
GtPharoUpgradeChange >> packageName [
	subject = #package ifTrue: [ ^ key ].
	^ self record packageName
]

{ #category : #printing }
GtPharoUpgradeChange >> printOn: aStream [
	aStream nextPutAll: self description
]

{ #category : #accessing }
GtPharoUpgradeChange >> record [
	^ newRecord ifNil: [ oldRecord ]
]

{ #category : #sources }
GtPharoUpgradeChange >> sourceKey [
	^ key
]

{ #category : #sources }
GtPharoUpgradeChange >> sourceTable [
	"A package has no source; its name can also be a class name, as Beacon"

	^ subject = #package ifTrue: [ nil ] ifFalse: [ keyTable ]
]

{ #category : #accessing }
GtPharoUpgradeChange >> subject [
	^ subject
]

{ #category : #accessing }
GtPharoUpgradeChange >> subject: aSymbol [
	subject := aSymbol
]
