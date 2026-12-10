"
I am a group of Pharo changes (GtPharoUpgradeChange), grouped also by grade and by kind.
"
Class {
	#name : #GtPharoUpgradeChangeGroup,
	#superclass : #GtPharoUpgradeGroup,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeChangeGroup class >> defaultTitle [
	^ 'Pharo changes'
]

{ #category : #views }
GtPharoUpgradeChangeGroup class >> itemColumns [
	^ {{'Key'.
			[ :each | each key asString ].
			nil}.
		{'Change'.
			[ :each | each kindAndSubject ].
			140}.
		{'Grade'.
			[ :each | each grade ].
			110}}
]

{ #category : #grouping }
GtPharoUpgradeChangeGroup >> byGrade [
	^ self groupsBy: [ :each | each grade ]
]

{ #category : #grouping }
GtPharoUpgradeChangeGroup >> byKind [
	^ self groupsBy: [ :each | each kindAndSubject ]
]

{ #category : #views }
GtPharoUpgradeChangeGroup >> gtByGradeFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By grade'
		priority: 4
		question: 'Which changes are real, and which only formatting or a package move?'
		groups: self byGrade
]

{ #category : #views }
GtPharoUpgradeChangeGroup >> gtByKindFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By kind'
		priority: 5
		question: 'What did Pharo add, remove or modify: methods, classes or packages?'
		groups: self byKind
]
