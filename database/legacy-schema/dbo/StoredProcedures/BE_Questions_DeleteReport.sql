






CREATE PROCEDURE [dbo].[BE_Questions_DeleteReport]
@questionId bigInt
AS
	SET NOCOUNT OFF;


delete from reports 
WHERE reportId In 

(SELECT distinct RQ.reportId from reportsQuestions as RQ
where RQ.questionId =@questionId
)
--Added by Monem on 6 Augest To delete all reports that Not belong to questions

delete from reports 
WHERE reportId not In 

(SELECT distinct RQ.reportId from reportsQuestions as RQ)

GO

