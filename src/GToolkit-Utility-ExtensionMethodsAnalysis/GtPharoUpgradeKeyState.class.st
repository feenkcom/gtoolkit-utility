"
I am the state of one key (method or class) in one image of the key table: the image role (#old, #gt, #new) and the record of the key in that image, nil when the key is absent there.
In the new base I also tell what an absent method inherits there (inheritedFrom) and, for a class name the new base keeps only as an alias global, its alias target. The alias target is set on class rows and on the method rows of such a class: the rules leave those to Renamed.
A later step adds roles (for example a previous Pharo build) and facts without changing the rules that read me.
"
Class {
	#name : #GtPharoUpgradeKeyState,
	#superclass : #Object,
	#instVars : [
		'role',
		'record',
		'inheritedFrom',
		'aliasTarget',
		'isDeprecated'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeKeyState class >> role: aRole record: aRecordOrNil [
	^ self new
		role: aRole;
		record: aRecordOrNil;
		yourself
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> aliasTarget [
	"The class an alias global of a gone class name points to, e.g. ReChange for RBRefactoryChange"

	^ aliasTarget
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> aliasTarget: aClassNameOrNil [
	aliasTarget := aClassNameOrNil
]

{ #category : #printing }
GtPharoUpgradeKeyState >> description [
	^ String
		streamContents: [ :s | 
			s nextPutAll: (record ifNil: [ 'absent' ] ifNotNil: [ record stateDescription ]).
			self isDeprecated ifTrue: [ s nextPutAll: ' (deprecated package)' ].
			inheritedFrom ifNotNil: [ s nextPutAll: ', inherits ' , inheritedFrom key ].
			aliasTarget ifNotNil: [ s nextPutAll: ', alias of ' , aliasTarget ] ]
]

{ #category : #testing }
GtPharoUpgradeKeyState >> hasSameContentAs: aState [
	^ self isPresent
		ifTrue: [ aState isPresent and: [ record hasSameContentAs: aState record ] ]
		ifFalse: [ aState isPresent not ]
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> inheritedFrom [
	"The method record a class without its own method inherits in this image, through superclasses, traits and the metaclass chain"

	^ inheritedFrom
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> inheritedFrom: aMethodRecordOrNil [
	inheritedFrom := aMethodRecordOrNil
]

{ #category : #testing }
GtPharoUpgradeKeyState >> isDeprecated [
	^ isDeprecated = true
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> isDeprecated: aBoolean [
	isDeprecated := aBoolean
]

{ #category : #testing }
GtPharoUpgradeKeyState >> isPresent [
	^ record notNil
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> packageName [
	^ record ifNotNil: [ record packageName ]
]

{ #category : #printing }
GtPharoUpgradeKeyState >> printOn: aStream [
	aStream
		nextPutAll: role;
		nextPutAll: ': ';
		nextPutAll: self description
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> record [
	^ record
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> record: aRecordOrNil [
	record := aRecordOrNil
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> role [
	^ role
]

{ #category : #accessing }
GtPharoUpgradeKeyState >> role: aSymbol [
	role := aSymbol
]
