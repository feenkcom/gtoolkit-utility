"
I am the definition of one class or trait in a snapshot. Two records have the same definition when their definitionFields are equal (trait flag, superclass, slots, class variables, shared pools, trait composition); package and tag are compared apart (hasSamePlaceAs:), so a move is not a definition change.
"
Class {
	#name : #GtPharoUpgradeClassRecord,
	#superclass : #Object,
	#instVars : [
		'name',
		'isTrait',
		'superclassName',
		'instanceSlots',
		'classSlots',
		'classVariables',
		'sharedPools',
		'traitComposition',
		'packageName',
		'tagName'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeClassRecord class >> fromFields: anArray [
	^ self new
		name: (anArray at: 1) asSymbol;
		isTrait: (anArray at: 2) = '1';
		superclassName: ((anArray at: 3) ifEmpty: [ nil ] ifNotEmpty: [ :s | s asSymbol ]);
		instanceSlots: (anArray at: 4);
		classSlots: (anArray at: 5);
		classVariables: (anArray at: 6);
		sharedPools: (anArray at: 7);
		traitComposition: (anArray at: 8);
		packageName: (anArray at: 9) asSymbol;
		tagName: (anArray at: 10) asSymbol;
		yourself
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> classSlotNames [
	^ ((classSlots substrings: ' ')
		select: [ :each | each size > 1 and: [ each first = $# ] ]
		thenCollect: [ :each | each allButFirst ]) asArray
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> classSlots [
	^ classSlots
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> classSlots: aString [
	classSlots := aString
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> classVariableNames [
	^ (classVariables substrings: ' ') asArray
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> classVariables [
	^ classVariables
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> classVariables: aString [
	classVariables := aString
]

{ #category : #printing }
GtPharoUpgradeClassRecord >> definitionDescription [
	^ String
		streamContents: [ :s | 
			s
				nextPutAll: (superclassName ifNil: [ 'trait' ]);
				nextPutAll: ' << #';
				nextPutAll: name;
				cr.
			s
				nextPutAll: '  slots: ';
				nextPutAll: instanceSlots;
				cr.
			s
				nextPutAll: '  class slots: ';
				nextPutAll: classSlots;
				cr.
			s
				nextPutAll: '  class variables: ';
				nextPutAll: classVariables;
				cr.
			s
				nextPutAll: '  shared pools: ';
				nextPutAll: sharedPools;
				cr.
			s
				nextPutAll: '  traits: ';
				nextPutAll: traitComposition;
				cr.
			s
				nextPutAll: '  package: ';
				nextPutAll: packageName;
				nextPutAll: ' tag: ';
				nextPutAll: tagName ]
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> definitionFields [
	^ {isTrait.
		superclassName.
		instanceSlots.
		classSlots.
		classVariables.
		sharedPools.
		traitComposition}
]

{ #category : #testing }
GtPharoUpgradeClassRecord >> hasSameContentAs: aRecord [
	^ self hasSameDefinitionAs: aRecord
]

{ #category : #testing }
GtPharoUpgradeClassRecord >> hasSameDefinitionAs: aRecord [
	^ aRecord notNil and: [ self definitionFields = aRecord definitionFields ]
]

{ #category : #testing }
GtPharoUpgradeClassRecord >> hasSamePlaceAs: aRecord [
	^ packageName = aRecord packageName and: [ tagName = aRecord tagName ]
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> instanceSlotNames [
	"From slot definition strings such as #a #b => WeakSlot"

	^ ((instanceSlots substrings: ' ')
		select: [ :each | each size > 1 and: [ each first = $# ] ]
		thenCollect: [ :each | each allButFirst ]) asArray
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> instanceSlots [
	^ instanceSlots
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> instanceSlots: aString [
	instanceSlots := aString
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> isTrait [
	^ isTrait
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> isTrait: aBoolean [
	isTrait := aBoolean
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> key [
	^ name
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> name [
	^ name
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> name: aSymbol [
	name := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> packageName [
	^ packageName
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> packageName: aSymbol [
	packageName := aSymbol
]

{ #category : #printing }
GtPharoUpgradeClassRecord >> printOn: aStream [
	aStream nextPutAll: name
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> sharedPools [
	^ sharedPools
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> sharedPools: aString [
	sharedPools := aString
]

{ #category : #printing }
GtPharoUpgradeClassRecord >> stateDescription [
	^ packageName , ' ' , self definitionDescription
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> superclassName [
	^ superclassName
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> superclassName: aSymbol [
	superclassName := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> tagName [
	^ tagName
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> tagName: aSymbol [
	tagName := aSymbol
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> traitComposition [
	^ traitComposition
]

{ #category : #accessing }
GtPharoUpgradeClassRecord >> traitComposition: aString [
	traitComposition := aString
]
