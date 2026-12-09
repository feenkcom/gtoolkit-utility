Extension { #name : #PharoLinkTestCaseFailure }

{ #category : #'*GToolkit-PharoDebug' }
PharoLinkTestCaseFailure >> gtViewFramesFor: aView [
	<gtView>
	self exceptionTrace ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Frames';
		question: 'Which stack frames led to this test failure?';
		priority: 20;
		object: [ (GtPharoDebugLogInspector new string: self exceptionTrace) parseLogEntries
				first ];
		view: #gtViewFramesFor:
]
