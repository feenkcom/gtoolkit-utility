"
I am a titled, typed group of objects of the upgrade analysis. I behave like a collection (TGtGroupWithItems): select:, reject: and sorted: answer a group of my class with my title.
My views list my items with the columns of my class (itemColumns) and group them by package and by class; each grouping is a tree whose nodes are again groups, so a node opens on the same views. A grouping with fewer than two non-empty groups is hidden.
The trees of the reports are built with treeIn:groups:, so their group nodes open as groups too.
"
Class {
	#name : #GtPharoUpgradeGroup,
	#superclass : #Object,
	#traits : 'TGtGroupWithItems',
	#classTraits : 'TGtGroupWithItems classTrait',
	#instVars : [
		'title'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #views }
GtPharoUpgradeGroup class >> addItemColumnsTo: aView [
	self itemColumns
		withIndexDo: [ :aColumn :anIndex | 
			| title width text |
			title := aColumn first.
			width := aColumn third.
			text := [ :each | 
				self
					textOf: each
					in: aColumn
					isFirst: anIndex = 1 ].
			width
				ifNil: [ aView column: title text: text ]
				ifNotNil: [ aView
						column: title
						text: text
						width: width ] ].
	^ aView
]

{ #category : #accessing }
GtPharoUpgradeGroup class >> defaultTitle [
	^ self subclassResponsibility
]

{ #category : #views }
GtPharoUpgradeGroup class >> itemColumns [
	"Each column: title, text of an item, width or nil"

	^ self subclassResponsibility
]

{ #category : #views }
GtPharoUpgradeGroup class >> textOf: anItemOrGroup in: aColumn isFirst: aBoolean [
	"A group node of a tree shows its label in the first column only"

	(anItemOrGroup isKindOf: GtPharoUpgradeGroup)
		ifTrue: [ ^ aBoolean ifTrue: [ anItemOrGroup label ] ifFalse: [ '' ] ].
	^ (aColumn second value: anItemOrGroup) ifNil: [ '' ]
]

{ #category : #'instance creation' }
GtPharoUpgradeGroup class >> title: aString items: aCollection [
	^ (self withAll: aCollection)
		title: aString;
		yourself
]

{ #category : #views }
GtPharoUpgradeGroup class >> treeIn: aView groups: aBlock [
	^ self
		addItemColumnsTo: (aView columnedTree
				items: aBlock;
				children: [ :each | (each isKindOf: GtPharoUpgradeGroup) ifTrue: [ each items ] ifFalse: [ #() ] ])
]

{ #category : #grouping }
GtPharoUpgradeGroup >> byClass [
	^ self groupsBy: [ :each | each keyClassName ]
]

{ #category : #grouping }
GtPharoUpgradeGroup >> byPackage [
	^ self groupsBy: [ :each | each packageName ]
]

{ #category : #accessing }
GtPharoUpgradeGroup >> compiledMethodsInGt [
	^ GtPharoCompiledMethodGroup
		withAll: (self items
				collect: [ :each | each compiledMethodInGt ]
				thenSelect: [ :each | each notNil ]) asOrderedCollection removeDuplicates
]

{ #category : #enumerating }
GtPharoUpgradeGroup >> count: aBlock [
	^ self items count: aBlock
]

{ #category : #views }
GtPharoUpgradeGroup >> groupingIn: aView title: aTitle priority: aNumber question: aQuestion groups: someGroups [
	"The groups can be of another class than mine: a work group groups its impacts. Empty groups are left out; they only show in the reports' trees"

	| shown |
	shown := someGroups reject: [ :each | each isEmpty ].
	shown size < 2 ifTrue: [ ^ aView empty ].
	^ (shown first class treeIn: aView groups: [ shown ])
		title: aTitle;
		priority: aNumber;
		question: aQuestion;
		yourself
]

{ #category : #grouping }
GtPharoUpgradeGroup >> groupsAt: someValues by: aBlock [
	"One group per value, in the order of the values, also when empty"

	^ someValues
		collect: [ :aValue | 
			self class
				title: aValue asString
				items: (self items select: [ :each | (aBlock value: each) = aValue ]) ]
]

{ #category : #grouping }
GtPharoUpgradeGroup >> groupsBy: aBlock [
	"Sorted by title; the items without a value are in the group '-'"

	| byTitle |
	byTitle := Dictionary new.
	self items
		do: [ :each | 
			(byTitle
				at: ((aBlock value: each) ifNil: [ '-' ]) asString
				ifAbsentPut: [ OrderedCollection new ]) add: each ].
	^ byTitle keys sorted
		collect: [ :aTitle | self class title: aTitle items: (byTitle at: aTitle) ]
]

{ #category : #views }
GtPharoUpgradeGroup >> gtByClassFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By class'
		priority: 3
		question: 'On which classes are these items?'
		groups: self byClass
]

{ #category : #views }
GtPharoUpgradeGroup >> gtByPackageFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By package'
		priority: 2
		question: 'In which packages are these items?'
		groups: self byPackage
]

{ #category : #views }
GtPharoUpgradeGroup >> gtItemsFor: aView [
	<gtView>
	^ (self class addItemColumnsTo: aView columnedList)
		title: 'Items';
		priority: 1;
		question: 'Which items are in this group?';
		items: [ self items ];
		yourself
]

{ #category : #views }
GtPharoUpgradeGroup >> gtMethodsInGtFor: aView [
	<gtView>
	| methods |
	methods := self compiledMethodsInGt.
	methods ifEmpty: [ ^ aView empty ].
	^ aView forward
		title: 'Methods in GT';
		priority: 20;
		question: 'Which methods of this image are these items about, to browse them in Coder?';
		object: [ methods ];
		view: #gtItemsFor:
]

{ #category : #accessing }
GtPharoUpgradeGroup >> label [
	^ self title , ' (' , self size printString , ')'
]

{ #category : #enumerating }
GtPharoUpgradeGroup >> noneSatisfy: aBlock [
	^ self items noneSatisfy: aBlock
]

{ #category : #printing }
GtPharoUpgradeGroup >> printOn: aStream [
	aStream nextPutAll: self label
]

{ #category : #enumerating }
GtPharoUpgradeGroup >> reject: aBlock [
	^ self class title: title items: (self items reject: aBlock)
]

{ #category : #enumerating }
GtPharoUpgradeGroup >> select: aBlock [
	^ self class title: title items: (self items select: aBlock)
]

{ #category : #enumerating }
GtPharoUpgradeGroup >> select: aSelectBlock thenCollect: aCollectBlock [
	^ self items select: aSelectBlock thenCollect: aCollectBlock
]

{ #category : #enumerating }
GtPharoUpgradeGroup >> sorted: aBlock [
	^ self class title: title items: (self items sorted: aBlock)
]

{ #category : #accessing }
GtPharoUpgradeGroup >> title [
	^ title ifNil: [ self class defaultTitle ]
]

{ #category : #accessing }
GtPharoUpgradeGroup >> title: aString [
	title := aString ifNotNil: [ aString asString ]
]
