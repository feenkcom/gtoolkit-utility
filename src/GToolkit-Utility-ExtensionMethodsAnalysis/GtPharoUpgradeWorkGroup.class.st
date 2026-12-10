"
I am a titled group of work items of the port workbench: a load phase or an owner. Work items have no package or class: my groupings and my methods in GT are those of my findings (impacts).
"
Class {
	#name : #GtPharoUpgradeWorkGroup,
	#superclass : #GtPharoUpgradeGroup,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeWorkGroup class >> defaultTitle [
	^ 'Work items'
]

{ #category : #views }
GtPharoUpgradeWorkGroup class >> itemColumns [
	^ {{'Item'.
			[ :each | each workListLabel ].
			nil}.
		{'Findings'.
			[ :each | each workListCount ].
			70}.
		{'Note'.
			[ :each | each workListNote ].
			nil}}
]

{ #category : #grouping }
GtPharoUpgradeWorkGroup >> byClass [
	^ self impacts byClass
]

{ #category : #grouping }
GtPharoUpgradeWorkGroup >> byPackage [
	^ self impacts byPackage
]

{ #category : #accessing }
GtPharoUpgradeWorkGroup >> compiledMethodsInGt [
	^ self impacts compiledMethodsInGt
]

{ #category : #views }
GtPharoUpgradeWorkGroup >> gtImpactsFor: aView [
	<gtView>
	^ (self impacts gtItemsFor: aView)
		title: 'Findings';
		priority: 4;
		question: 'Which findings do these work items hold?';
		yourself
]

{ #category : #accessing }
GtPharoUpgradeWorkGroup >> impacts [
	^ GtPharoUpgradeImpactGroup
		withAll: (self items flatCollect: [ :each | each impacts asArray ])
]

{ #category : #'work list' }
GtPharoUpgradeWorkGroup >> workListChildren [
	^ items
]

{ #category : #'work list' }
GtPharoUpgradeWorkGroup >> workListCount [
	^ items inject: 0 into: [ :sum :each | sum + each workListCount ]
]

{ #category : #'work list' }
GtPharoUpgradeWorkGroup >> workListLabel [
	^ self title
]

{ #category : #'work list' }
GtPharoUpgradeWorkGroup >> workListNote [
	^ items size printString , ' items'
]
