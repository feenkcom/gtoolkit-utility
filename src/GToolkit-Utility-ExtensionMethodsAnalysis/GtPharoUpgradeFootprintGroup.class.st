"
I am a group of footprint entries (GtPharoUpgradeFootprintEntry), grouped also by kind, repository, origin and gtPharoPatch: argument.
"
Class {
	#name : #GtPharoUpgradeFootprintGroup,
	#superclass : #GtPharoUpgradeGroup,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeFootprintGroup class >> defaultTitle [
	^ 'Footprint entries'
]

{ #category : #views }
GtPharoUpgradeFootprintGroup class >> itemColumns [
	^ {{'Entry'.
			[ :each | each description ].
			nil}.
		{'Package'.
			[ :each | each packageName ].
			nil}.
		{'Origin'.
			[ :each | each origin ].
			90}.
		{'gtPharoPatch:'.
			[ :each | each patchArgument ifNil: [ '-' ] ].
			100}}
]

{ #category : #grouping }
GtPharoUpgradeFootprintGroup >> byKind [
	^ self groupsAt: GtPharoUpgradeFootprintEntry kinds by: [ :each | each kind ]
]

{ #category : #grouping }
GtPharoUpgradeFootprintGroup >> byOrigin [
	^ self groupsBy: [ :each | each origin ]
]

{ #category : #grouping }
GtPharoUpgradeFootprintGroup >> byPatchArgument [
	^ self groupsBy: [ :each | each patchArgument ]
]

{ #category : #grouping }
GtPharoUpgradeFootprintGroup >> byRepository [
	^ self groupsBy: [ :each | each repositoryName ]
]

{ #category : #views }
GtPharoUpgradeFootprintGroup >> gtByKindFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By kind'
		priority: 4
		question: 'By which mechanism does GT change Pharo here?'
		groups: self byKind
]

{ #category : #views }
GtPharoUpgradeFootprintGroup >> gtByOriginFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By origin'
		priority: 6
		question: 'Which changes come from GT-authored code, and which from forks?'
		groups: self byOrigin
]

{ #category : #views }
GtPharoUpgradeFootprintGroup >> gtByPatchArgumentFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By gtPharoPatch:'
		priority: 7
		question: 'Which changes carry which gtPharoPatch: argument, and which none?'
		groups: self byPatchArgument
]

{ #category : #views }
GtPharoUpgradeFootprintGroup >> gtByRepositoryFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By repository'
		priority: 5
		question: 'Which GT repositories hold these changes?'
		groups: self byRepository
]
