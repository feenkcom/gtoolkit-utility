"
I am a group of pragma candidates (GtPharoUpgradePragmaCandidate), grouped also by list, action and repository. I export as TSV.
"
Class {
	#name : #GtPharoUpgradeCandidateGroup,
	#superclass : #GtPharoUpgradeGroup,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeCandidateGroup class >> defaultTitle [
	^ 'Candidates'
]

{ #category : #views }
GtPharoUpgradeCandidateGroup class >> itemColumns [
	^ {{'Method'.
			[ :each | each key ].
			nil}.
		{'Action'.
			[ :each | each action ].
			110}.
		{'Package'.
			[ :each | each packageName ].
			nil}.
		{'Repository'.
			[ :each | each repositoryName ].
			nil}.
		{'Base method'.
			[ :each | each baseKey ].
			nil}}
]

{ #category : #grouping }
GtPharoUpgradeCandidateGroup >> byAction [
	^ self groupsBy: [ :each | each action ]
]

{ #category : #grouping }
GtPharoUpgradeCandidateGroup >> byList [
	^ self groupsAt: GtPharoUpgradePragmaCandidate lists by: [ :each | each list ]
]

{ #category : #grouping }
GtPharoUpgradeCandidateGroup >> byRepository [
	^ self groupsBy: [ :each | each repositoryName ]
]

{ #category : #views }
GtPharoUpgradeCandidateGroup >> gtByActionFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By action'
		priority: 5
		question: 'What is to do with these methods: add the pragma, remove the method, review, keep?'
		groups: self byAction
]

{ #category : #views }
GtPharoUpgradeCandidateGroup >> gtByListFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By list'
		priority: 4
		question: 'In which candidate list is each method?'
		groups: self byList
]

{ #category : #views }
GtPharoUpgradeCandidateGroup >> gtByRepositoryFor: aView [
	<gtView>
	^ self
		groupingIn: aView
		title: 'By repository'
		priority: 6
		question: 'Which GT repositories hold these methods, so who changes them?'
		groups: self byRepository
]

{ #category : #exporting }
GtPharoUpgradeCandidateGroup >> tsv [
	| tab |
	tab := String with: Character tab.
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: (tab join: GtPharoUpgradePragmaCandidate tsvColumns);
				lf.
			self
				do: [ :each | 
					aStream
						nextPutAll: (tab join: each tsvFields);
						lf ] ]
]
