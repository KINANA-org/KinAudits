






CREATE PROCEDURE [dbo].[BE_Reports_Search]
@surveyId int,
@reportNameEn varchar(255) =null,
@reportName nvarchar(255)= null,
@isActive bit,
@reportTypeId int

AS
SELECT DISTINCT reports.[reportId]
		,reports.[reportName]
      ,reports.[reportNameEN]
      ,reports.[reportTypeId]
      ,reports.[isAppRecord]
      ,reports.[isActive]
      ,ISNULL(reports.[remarks],'')'remarks'
	 

 --,surveysReports.surveyId
 ,RT.reportTypeName FROM reports 
inner Join surveysReports
 on surveysReports.reportId = reports.reportId 
 inner join reportTypes as RT
 On RT.reportTypeId = reports.reportTypeId
 WHERE 

 ( surveysReports.surveyId = @surveyId  OR @surveyId is Null) 
 and ( reports.[reportName] LIKE '%'+ @reportName+'%' OR @reportName is Null OR reports.[reportNameEN] LIKE '%'+ @reportNameEn+'%') 
 and (reports.[reportTypeId] = @reportTypeId or @reportTypeId is null)
 and (reports.[isActive] = @isActive or @isActive is  null)

  order by reportId desc

GO

