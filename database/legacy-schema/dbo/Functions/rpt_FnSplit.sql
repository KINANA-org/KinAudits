CREATE FUNCTION [dbo].[rpt_FnSplit]
(
@List nvarchar(MAX)
)  
RETURNS @RtnValue table 
(

Id int identity(1,1),
Value nvarchar(10)
--Value nvarchar
) 
AS  
BEGIN
While (Charindex(',',@List)>0)
Begin 
Insert Into @RtnValue (value)
Select
Value = ltrim(rtrim(Substring(@List,1,Charindex(',',@List)-1))) 
Set @List = Substring(@List,Charindex(',',@List)+len(','),len(@List))
End 

Insert Into @RtnValue (Value)
Select Value = ltrim(rtrim(@List))
Return
END

GO

