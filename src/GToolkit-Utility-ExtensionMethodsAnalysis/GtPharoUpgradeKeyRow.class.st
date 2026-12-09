"
I am one row of the key table: one method or class key, its state in each image (old base, GT, new base), the Pharo change of the key (nil when the old and new base agree) and the GT footprint entries on the key.
The impact rules test one row each. My source views (TGtPharoUpgradeWithSources) diff the key across the three images through my table.
"
Class {
	#name : #GtPharoUpgradeKeyRow,
	#superclass : #Object,
	#traits : 'TGtPharoUpgradeWithSources',
	#classTraits : 'TGtPharoUpgradeWithSources classTrait',
	#instVars : [
		'key',
		'subject',
		'states',
		'change',
		'entries',
		'table'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeKeyRow class >> key: aKey subject: aSubject [
	^ self new
		setKey: aKey subject: aSubject;
		yourself
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> addState: aKeyState [
	states at: aKeyState role put: aKeyState
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> anyRecord [
	states do: [ :each | each record ifNotNil: [ :aRecord | ^ aRecord ] ].
	^ nil
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> basePackageNames [
	^ ({#old.
		#new}
		collect: [ :each | (self stateAt: each) packageName ]
		thenSelect: [ :each | each notNil ]) asSet
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> change [
	^ change
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> change: aChangeOrNil [
	change := aChangeOrNil
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> className [
	^ self isClass ifTrue: [ key ] ifFalse: [ self anyRecord className ]
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> entries [
	^ entries
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> entries: aCollection [
	entries := aCollection
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> entryOfKind: aKindOrKinds [
	^ entries
		detect: [ :each | 
			aKindOrKinds isSymbol
				ifTrue: [ each kind = aKindOrKinds ]
				ifFalse: [ aKindOrKinds includes: each kind ] ]
		ifNone: [ nil ]
]

{ #category : #views }
GtPharoUpgradeKeyRow >> gtEntriesFor: aView [
	<gtView>
	entries ifEmpty: [ ^ aView empty ].
	^ aView columnedList
		title: 'Footprint';
		priority: 7;
		question: 'How does GT change this key?';
		items: [ entries ];
		column: 'Kind' text: [ :each | each kind ];
		column: 'Package' text: [ :each | each packageName ];
		column: 'Origin' text: [ :each | each origin ]
]

{ #category : #views }
GtPharoUpgradeKeyRow >> gtStatesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'States';
		priority: 1;
		question: 'What is this key in the old base, the GT image and the new base?';
		items: [ states values ];
		column: 'Image'
			text: [ :each | each role ]
			width: 80;
		column: 'State' text: [ :each | each description ]
]

{ #category : #testing }
GtPharoUpgradeKeyRow >> hasRealChange [
	^ change notNil and: [ change isReal ]
]

{ #category : #testing }
GtPharoUpgradeKeyRow >> hasRealChangeOfKind: aKindOrKinds [
	^ self hasRealChange
		and: [ aKindOrKinds isSymbol
				ifTrue: [ change kind = aKindOrKinds ]
				ifFalse: [ aKindOrKinds includes: change kind ] ]
]

{ #category : #testing }
GtPharoUpgradeKeyRow >> is: aRole sameAs: anotherRole [
	^ (self stateAt: aRole) hasSameContentAs: (self stateAt: anotherRole)
]

{ #category : #testing }
GtPharoUpgradeKeyRow >> isClass [
	^ subject = #class
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> isMeta [
	^ self anyRecord isMeta
]

{ #category : #testing }
GtPharoUpgradeKeyRow >> isMethod [
	^ subject = #method
]

{ #category : #testing }
GtPharoUpgradeKeyRow >> isPresentIn: aRole [
	^ (self stateAt: aRole) isPresent
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> key [
	^ key
]

{ #category : #printing }
GtPharoUpgradeKeyRow >> printOn: aStream [
	aStream nextPutAll: key asString.
	change
		ifNotNil: [ aStream
				nextPutAll: ' (';
				nextPutAll: change kind;
				nextPutAll: ')' ]
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> recordAt: aRole [
	^ (self stateAt: aRole) record
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> selector [
	^ self anyRecord selector
]

{ #category : #initialization }
GtPharoUpgradeKeyRow >> setKey: aKey subject: aSubject [
	key := aKey.
	subject := aSubject.
	states := OrderedDictionary new.
	entries := #()
]

{ #category : #sources }
GtPharoUpgradeKeyRow >> sourceKey [
	^ key
]

{ #category : #sources }
GtPharoUpgradeKeyRow >> sourceTable [
	^ table
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> stateAt: aRole [
	^ states at: aRole ifAbsent: [ GtPharoUpgradeKeyState role: aRole record: nil ]
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> states [
	^ states
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> subject [
	^ subject
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> table [
	^ table
]

{ #category : #accessing }
GtPharoUpgradeKeyRow >> table: aKeyTable [
	table := aKeyTable
]
