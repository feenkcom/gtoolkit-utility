"
I am the 3-way view of one class definition: the old base, GT and the new base. Per field (instance slots, class slots, class variables) I tell what Pharo changes and what GT changes, and the names GT keeps that Pharo removes (e.g. WorkingSession: Pharo removes properties, GT keeps it and adds id). The superclass and the traits are shown on both sides: what Pharo changes and what GT changes. A move to another package or tag (both named) is kept apart from the definition.
hasSlotConflict: Pharo removes a name, or Pharo and GT add the same name, or Pharo adds a name GT's definition lacks; the workbench puts such a Conflict in load phase 1.
"
Class {
	#name : #GtPharoUpgradeClassMerge,
	#superclass : #Object,
	#instVars : [
		'name',
		'old',
		'gt',
		'new'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeClassMerge class >> fields [
	^ #(#instanceSlotNames #classSlotNames #classVariableNames)
]

{ #category : #accessing }
GtPharoUpgradeClassMerge class >> labelOf: aField [
	^ {#instanceSlotNames -> 'slot'.
		#classSlotNames -> 'class-side slot'.
		#classVariableNames -> 'class variable'.
		#superclassName -> 'superclass'.
		#traitComposition -> 'traits'} asDictionary at: aField
]

{ #category : #'instance creation' }
GtPharoUpgradeClassMerge class >> row: aClassRow [
	^ self new
		setName: aClassRow key
		old: (aClassRow recordAt: #old)
		gt: (aClassRow recordAt: #gt)
		new: (aClassRow recordAt: #new)
]

{ #category : #accessing }
GtPharoUpgradeClassMerge >> changeOf: aWhat by: aBlock [
	| parts from |
	old ifNil: [ ^ nil ].
	parts := OrderedCollection new.
	from := (aBlock value: old) asString.
	(new notNil and: [ (aBlock value: new) asString ~= from ])
		ifTrue: [ parts
				add: 'Pharo changes ' , aWhat , ' from ' , from , ' to '
						, (aBlock value: new) asString ].
	(aBlock value: gt) asString ~= from
		ifTrue: [ parts
				add: 'GT changes ' , aWhat , ' from ' , from , ' to ' , (aBlock value: gt) asString ].
	^ parts ifEmpty: [ nil ] ifNotEmpty: [ '; ' join: parts ]
]

{ #category : #accessing }
GtPharoUpgradeClassMerge >> changesAt: aField [
	"What Pharo and GT each change in one field, and the names GT keeps that Pharo removes"

	| oldNames gtNames newNames |
	oldNames := self namesIn: old at: aField.
	gtNames := self namesIn: gt at: aField.
	newNames := self namesIn: new at: aField.
	^ OrderedDictionary new
		at: 'Pharo removes' put: (oldNames copyWithoutAll: newNames);
		at: 'Pharo adds' put: (newNames copyWithoutAll: oldNames);
		at: 'GT adds' put: (gtNames copyWithoutAll: oldNames);
		at: 'GT removes' put: (oldNames copyWithoutAll: gtNames);
		at: 'GT keeps what Pharo removes'
			put: ((oldNames copyWithoutAll: newNames) select: [ :each | gtNames includes: each ]);
		yourself
]

{ #category : #printing }
GtPharoUpgradeClassMerge >> description [
	| parts |
	parts := OrderedCollection new.
	self superclassChange ifNotNil: [ :aString | parts add: aString ].
	self traitChange ifNotNil: [ :aString | parts add: aString ].
	self class fields
		do: [ :aField | 
			(self changesAt: aField)
				keysAndValuesDo: [ :aChange :someNames | 
					someNames
						ifNotEmpty: [ parts
								add: (self
										phraseFor: aChange
										field: aField
										names: someNames) ] ] ].
	self placeChange ifNotNil: [ :aString | parts add: aString ].
	^ '; ' join: parts
]

{ #category : #views }
GtPharoUpgradeClassMerge >> gtMergeFor: aView [
	<gtView>
	^ aView columnedList
		title: '3-way';
		priority: 1;
		question: 'What do Pharo and GT each change in this class definition?';
		items: [ #(#superclassName #traitComposition) , self class fields ];
		column: 'Field'
			text: [ :aField | self class labelOf: aField ]
			width: 110;
		column: 'Old base' text: [ :aField | self textIn: old at: aField ];
		column: 'GT' text: [ :aField | self textIn: gt at: aField ];
		column: 'New base' text: [ :aField | self textIn: new at: aField ];
		column: 'GT keeps what Pharo removes'
			text: [ :aField | 
				(self class fields includes: aField)
					ifTrue: [ ' ' join: ((self changesAt: aField) at: 'GT keeps what Pharo removes') ]
					ifFalse: [ '' ] ]
]

{ #category : #testing }
GtPharoUpgradeClassMerge >> hasSlotConflict [
	"A slot clash (GT and Pharo add the same name) or a removed slot: Pharo removes one, or Pharo adds one that GT's definition lacks, so loading GT's definition removes it"

	^ self class fields
		anySatisfy: [ :aField | 
			| changes |
			changes := self changesAt: aField.
			(changes at: 'Pharo removes') notEmpty
				or: [ ((changes at: 'GT adds') includesAny: (changes at: 'Pharo adds'))
						or: [ ((changes at: 'Pharo adds') copyWithoutAll: (self namesIn: gt at: aField))
								notEmpty ] ] ]
]

{ #category : #accessing }
GtPharoUpgradeClassMerge >> name [
	^ name
]

{ #category : #accessing }
GtPharoUpgradeClassMerge >> namesIn: aRecord at: aField [
	^ aRecord ifNil: [ #() ] ifNotNil: [ (aRecord perform: aField) asArray ]
]

{ #category : #printing }
GtPharoUpgradeClassMerge >> phraseFor: aChange field: aField names: someNames [
	| subject |
	subject := (self class labelOf: aField)
			, (someNames size > 1 ifTrue: [ 's ' ] ifFalse: [ ' ' ])
			, (' ' join: someNames).
	aChange = 'GT keeps what Pharo removes'
		ifTrue: [ ^ 'GT keeps ' , subject , ', which Pharo removes' ].
	^ aChange , ' ' , subject
]

{ #category : #accessing }
GtPharoUpgradeClassMerge >> placeChange [
	"Kept apart from the definition: a move to another package or tag"

	(old isNil or: [ new isNil or: [ old hasSamePlaceAs: new ] ]) ifTrue: [ ^ nil ].
	^ 'Pharo moves it from ' , (self placeOf: old) , ' to ' , (self placeOf: new)
]

{ #category : #printing }
GtPharoUpgradeClassMerge >> placeOf: aRecord [
	^ 'package ' , aRecord packageName , ' tag ' , aRecord tagName asString
]

{ #category : #printing }
GtPharoUpgradeClassMerge >> printOn: aStream [
	aStream
		nextPutAll: name;
		nextPutAll: ': ';
		nextPutAll: self description
]

{ #category : #initialization }
GtPharoUpgradeClassMerge >> setName: aClassName old: anOldRecord gt: aGtRecord new: aNewRecord [
	name := aClassName.
	old := anOldRecord.
	gt := aGtRecord ifNil: [ anOldRecord ].
	new := aNewRecord
]

{ #category : #accessing }
GtPharoUpgradeClassMerge >> superclassChange [
	"What Pharo and GT each do to the superclass"

	^ self changeOf: 'the superclass' by: [ :aRecord | aRecord superclassName ]
]

{ #category : #printing }
GtPharoUpgradeClassMerge >> textIn: aRecord at: aField [
	(self class fields includes: aField)
		ifTrue: [ ^ ' ' join: (self namesIn: aRecord at: aField) ].
	^ aRecord ifNil: [ '' ] ifNotNil: [ (aRecord perform: aField) asString ]
]

{ #category : #accessing }
GtPharoUpgradeClassMerge >> traitChange [
	"What Pharo and GT each do to the trait composition"

	^ self changeOf: 'the traits' by: [ :aRecord | aRecord traitComposition ]
]
